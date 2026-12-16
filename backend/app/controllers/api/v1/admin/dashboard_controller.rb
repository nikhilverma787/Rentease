module Api
  module V1
    module Admin
      class DashboardController < BaseController
        def show
          stats = TenantContext.with_rls_bypass(
            actor: current_user,
            reason: "super_admin_dashboard_overview",
            request_id: request.request_id,
            ip_address: request.remote_ip
          ) do
            {
              total_properties: Property.count,
              active_properties: Property.where(status: "active").count,
              total_property_admins: User.where(role: "property_admin").count,
              total_resident_accounts: User.where(role: "primary_resident").count,
              suspended_accounts: User.where(status: "suspended").count,
              total_units: Unit.count,
              active_occupancies: Occupancy.where(status: "active").count,
              recent_activity: AuditLog.order(created_at: :desc).limit(20).map do |log|
                {
                  id: log.id,
                  action: log.action,
                  actor_id: log.actor_id,
                  actor_role: log.actor_role,
                  property_id: log.property_id,
                  resource_type: log.resource_type,
                  resource_id: log.resource_id,
                  metadata: log.metadata,
                  created_at: log.created_at.iso8601
                }
              end
            }
          end

          render_success(stats)
        end
      end
    end
  end
end
