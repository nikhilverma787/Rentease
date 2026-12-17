module Api
  module V1
    module Admin
      class PropertyAdminsController < BaseController
        def index
          admins = User.where(role: "property_admin").includes(:managed_properties).order(:full_name)
          render_success(admins.map { |u| serialize_admin(u) })
        end

        def create
          admin_params = params.require(:property_admin).permit(:email, :full_name, :phone, :password, property_ids: [])
          raw_password = admin_params[:password].presence || SecureRandom.alphanumeric(20)
          activate_immediately = admin_params[:password].present?

          user = nil
          raw_token = nil

          User.transaction do
            user = User.create!(
              email: admin_params[:email],
              full_name: admin_params[:full_name],
              phone: admin_params[:phone],
              password: raw_password,
              role: "property_admin",
              status: activate_immediately ? "active" : "pending_activation"
            )

            Array(admin_params[:property_ids]).map(&:to_i).uniq.each do |prop_id|
              prop = Property.find(prop_id)
              PropertyAdmin.create!(
                property: prop,
                user: user,
                assigned_by: current_user,
                active: true,
                assigned_at: Time.current
              )
            end

            unless activate_immediately
              _, raw_token = Invitation.issue_for!(user: user, invited_by: current_user)
            end
          end

          AuditLogger.log!(
            actor: current_user,
            action: "property_admin_created",
            resource_type: "User",
            resource_id: user.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { email: user.email, status: user.status }
          )

          if raw_token.present?
            NotificationMailer.invitation_email(user, raw_token).deliver_later
          end

          payload = serialize_admin(user.reload)
          payload[:invitation_token] = raw_token if raw_token.present? && !Rails.env.production?
          render_success(payload, status: :created)
        end

        def update
          user = User.find_by!(id: params[:id], role: "property_admin")
          permitted = params.require(:property_admin).permit(:full_name, :phone, :status)
          user.update!(permitted)

          AuditLogger.log!(
            actor: current_user,
            action: "property_admin_updated",
            resource_type: "User",
            resource_id: user.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { status: user.status }
          )

          render_success(serialize_admin(user))
        end

        private

        def serialize_admin(user)
          {
            id: user.id,
            email: user.email,
            full_name: user.full_name,
            phone: user.phone,
            role: user.role,
            status: user.status,
            managed_properties: user.managed_properties.map { |p| { id: p.id, name: p.name, code: p.code } },
            created_at: user.created_at.iso8601
          }
        end
      end
    end
  end
end
