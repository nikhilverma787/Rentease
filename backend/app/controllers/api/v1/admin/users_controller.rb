module Api
  module V1
    module Admin
      class UsersController < BaseController
        def index
          users = User.order(created_at: :desc)
          users = users.where(role: params[:role]) if params[:role].present?
          users = users.where(status: params[:status]) if params[:status].present?
          render_success(users.map { |u| serialize_user(u) })
        end

        def update
          user = User.find(params[:id])
          permitted = params.require(:user).permit(:full_name, :phone, :status)

          if user.super_admin? && permitted[:status].present? && permitted[:status] != "active"
            render_error(code: "cannot_suspend_super_admin", message: "Super Admin accounts cannot be suspended or deactivated.", status: :unprocessable_entity)
            return
          end

          prev_status = user.status
          user.update!(permitted)

          AuditLogger.log!(
            actor: current_user,
            action: "user_account_updated",
            resource_type: "User",
            resource_id: user.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { previous_status: prev_status, new_status: user.status }
          )

          render_success(serialize_user(user))
        end
      end
    end
  end
end
