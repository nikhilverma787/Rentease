module Api
  module V1
    module Admin
      class AuditLogsController < BaseController
        def index
          logs = AuditLog.order(created_at: :desc)
          logs = logs.where(property_id: params[:property_id]) if params[:property_id].present?
          logs = logs.where(action: params[:action_name]) if params[:action_name].present?
          logs = logs.limit(params.fetch(:limit, 100).to_i.clamp(1, 500))

          render_success(logs.map do |log|
            {
              id: log.id,
              actor_id: log.actor_id,
              actor_role: log.actor_role,
              property_id: log.property_id,
              action: log.action,
              resource_type: log.resource_type,
              resource_id: log.resource_id,
              request_id: log.request_id,
              ip_address: log.ip_address,
              metadata: log.metadata,
              created_at: log.created_at.iso8601
            }
          end)
        end
      end
    end
  end
end
