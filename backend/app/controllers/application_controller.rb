class ApplicationController < ActionController::API
  include ActionController::Cookies
  include Pundit::Authorization
  include ApiResponse

  before_action :set_current_request_context
  before_action :authenticate_user!
  before_action :verify_csrf_token!

  rescue_from Pundit::NotAuthorizedError do
    render_error(code: "forbidden", message: "You are not authorized to perform this action.", status: :forbidden)
  end

  rescue_from ActiveRecord::RecordNotFound do
    render_error(code: "not_found", message: "The requested record was not found.", status: :not_found)
  end

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_error(
      code: "validation_error",
      message: e.record.errors.full_messages.to_sentence,
      status: :unprocessable_entity,
      details: e.record.errors.to_hash(true)
    )
  end

  rescue_from ActionController::ParameterMissing do |e|
    render_error(code: "bad_request", message: e.message, status: :bad_request)
  end

  rescue_from Date::Error do
    render_error(code: "invalid_date", message: "Invalid date format.", status: :unprocessable_entity)
  end

  rescue_from ActiveRecord::RecordNotUnique do
    render_error(code: "duplicate_record", message: "A conflicting record already exists.", status: :unprocessable_entity)
  end

  private

  attr_reader :current_user, :current_property, :current_occupancy

  def set_current_request_context
    Current.request_id = request.request_id
    Current.ip_address = request.remote_ip
  end

  def authenticate_user!
    user_id = session[:user_id]
    user = user_id.present? ? User.find_by(id: user_id) : nil

    if user&.active_for_authentication?
      @current_user = user
      Current.user = user
    else
      reset_session if user_id.present?
      render_error(code: "unauthorized", message: "Authentication required.", status: :unauthorized)
    end
  end

  def verify_csrf_token!
    return if request.get? || request.head? || request.options?
    return if session[:user_id].blank?

    expected = session[:csrf_token].to_s
    provided = request.headers["X-CSRF-Token"].to_s

    if expected.blank? || provided.blank? || !ActiveSupport::SecurityUtils.secure_compare(expected, provided)
      render_error(code: "invalid_csrf_token", message: "Invalid or missing CSRF token.", status: :forbidden)
    end
  end

  def issue_csrf_token!
    session[:csrf_token] ||= SecureRandom.urlsafe_base64(32)
    token = session[:csrf_token]
    response.set_header("X-CSRF-Token", token)
    cookies["XSRF-TOKEN"] = {
      value: token,
      httponly: false,
      same_site: :lax,
      secure: Rails.env.production? || ENV["SESSION_COOKIE_SECURE"] == "true"
    }
    token
  end

  def with_tenant_context(&block)
    if current_user.super_admin?
      render_error(
        code: "tenant_context_required",
        message: "Use admin endpoints for cross-property administration.",
        status: :forbidden
      )
      return
    end

    property = resolve_authorized_property
    return if performed?

    @current_property = property
    Current.property = property
    TenantContext.with_property(property, &block)
  end

  def resolve_authorized_property
    requested_property_id = request.headers["X-Property-Id"].presence || params[:property_id].presence

    if current_user.property_admin?
      if requested_property_id
        prop = current_user.managed_properties.find_by(id: requested_property_id)
        unless prop
          render_error(code: "forbidden", message: "You are not assigned to this property.", status: :forbidden)
          return nil
        end
        return prop
      end

      prop = current_user.managed_properties.order(:id).first
      unless prop
        render_error(code: "no_assigned_property", message: "No active property assigned to your account.", status: :unprocessable_entity)
        return nil
      end
      return prop
    end

    if current_user.primary_resident?
      requested_occ_id = request.headers["X-Occupancy-Id"].presence || params[:occupancy_id].presence
      occ = TenantContext.with_rls_bypass do
        if requested_occ_id
          current_user.occupancies.includes(:property, :unit).find_by(id: requested_occ_id)
        elsif requested_property_id
          current_user.occupancies.includes(:property, :unit).where(property_id: requested_property_id).order(move_in_date: :desc).first
        else
          current_user.active_occupancies.includes(:property, :unit).order(move_in_date: :desc).first ||
            current_user.occupancies.includes(:property, :unit).order(move_in_date: :desc).first
        end
      end

      unless occ
        render_error(code: "forbidden", message: "No authorized occupancy found for your household.", status: :forbidden)
        return nil
      end

      if requested_property_id && occ.property_id != requested_property_id.to_i
        render_error(code: "forbidden", message: "You do not have access to this property.", status: :forbidden)
        return nil
      end

      @current_occupancy = occ
      Current.occupancy = occ
      return occ.property
    end

    render_error(code: "forbidden", message: "Unsupported role.", status: :forbidden)
    nil
  end

  def serialize_user(user)
    {
      id: user.id,
      email: user.email,
      full_name: user.full_name,
      phone: user.phone,
      role: user.role,
      status: user.status,
      last_login_at: user.last_login_at&.iso8601,
      created_at: user.created_at.iso8601
    }
  end
end
