module Api
  module V1
    class AuthController < ApplicationController
      skip_before_action :authenticate_user!, only: %i[login password_forgot password_reset]
      skip_before_action :verify_csrf_token!, only: %i[login password_forgot password_reset]

      def login
        email = params.require(:email).to_s.strip.downcase
        password = params.require(:password).to_s

        user = User.find_by("LOWER(email) = ?", email)
        unless user&.authenticate(password)
          render_error(code: "invalid_credentials", message: "Invalid email or password.", status: :unauthorized)
          return
        end

        unless user.active_for_authentication?
          render_error(
            code: "account_inactive",
            message: "Your account is #{user.status.tr('_', ' ')}. Contact your administrator.",
            status: :forbidden
          )
          return
        end

        # Rotate session on login to prevent session fixation
        reset_session
        session[:user_id] = user.id
        csrf_token = issue_csrf_token!
        user.update_column(:last_login_at, Time.current)

        AuditLogger.log!(
          actor: user,
          action: "user_logged_in",
          resource_type: "User",
          resource_id: user.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(auth_payload(user, csrf_token))
      end

      def logout
        actor = current_user
        AuditLogger.log!(
          actor: actor,
          action: "user_logged_out",
          resource_type: "User",
          resource_id: actor.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )
        reset_session
        cookies.delete("XSRF-TOKEN")
        render_success({ logged_out: true })
      end

      def me
        csrf_token = issue_csrf_token!
        render_success(auth_payload(current_user, csrf_token))
      end

      def password_forgot
        email = params.require(:email).to_s.strip.downcase
        user = User.find_by("LOWER(email) = ?", email)

        if user&.active_for_authentication?
          raw_token = user.generate_password_reset_token!
          NotificationMailer.password_reset_email(user, raw_token).deliver_later
          AuditLogger.log!(
            actor: user,
            action: "password_reset_requested",
            resource_type: "User",
            resource_id: user.id,
            request_id: request.request_id,
            ip_address: request.remote_ip
          )
        end

        render_success({ message: "If an active account matches that email, reset instructions have been sent." })
      end

      def password_reset
        token = params.require(:token).to_s
        password = params.require(:password).to_s

        user = User.find_by_valid_reset_token(token)
        unless user
          render_error(code: "invalid_token", message: "Reset token is invalid or has expired.", status: :unprocessable_entity)
          return
        end

        user.transaction do
          user.update!(password: password)
          user.clear_password_reset_token!
        end

        AuditLogger.log!(
          actor: user,
          action: "password_reset_completed",
          resource_type: "User",
          resource_id: user.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success({ message: "Password has been reset successfully." })
      end

      private

      def auth_payload(user, csrf_token)
        properties = if user.property_admin?
          user.managed_properties.order(:name).map { |p| { id: p.id, name: p.name, code: p.code, property_type: p.property_type, status: p.status } }
        elsif user.primary_resident?
          TenantContext.with_rls_bypass do
            user.occupancies.includes(:property, :unit).order(move_in_date: :desc).map do |occ|
              {
                id: occ.property.id,
                name: occ.property.name,
                code: occ.property.code,
                occupancy_id: occ.id,
                occupancy_status: occ.status,
                unit_id: occ.unit_id,
                unit_number: occ.unit.unit_number
              }
            end
          end
        else
          []
        end

        {
          user: serialize_user(user),
          csrf_token: csrf_token,
          properties: properties
        }
      end
    end
  end
end
