module Api
  module V1
    class InvitationsController < ApplicationController
      skip_before_action :authenticate_user!, only: %i[accept]
      skip_before_action :verify_csrf_token!, only: %i[accept]

      def accept
        token = params.require(:token).to_s
        password = params.require(:password).to_s
        full_name = params[:full_name]

        invitation = Invitation.find_valid_by_token(token)
        unless invitation
          render_error(code: "invalid_invitation", message: "Invitation token is invalid or has expired.", status: :unprocessable_entity)
          return
        end

        invitation.accept!(password: password, full_name: full_name)
        user = invitation.user

        AuditLogger.log!(
          actor: user,
          property_id: invitation.property_id,
          action: "account_activated",
          resource_type: "User",
          resource_id: user.id,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        Notifications::DispatchService.notify!(
          user: user,
          property: invitation.property,
          event_type: "account_activation",
          title: "Welcome to RentEase",
          body: "Your RentEase account has been activated.",
          idempotency_key: "account_activation:#{user.id}"
        )

        reset_session
        session[:user_id] = user.id
        csrf_token = issue_csrf_token!

        render_success({ user: serialize_user(user), csrf_token: csrf_token }, status: :ok)
      end
    end
  end
end
