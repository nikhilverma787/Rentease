module Api
  module V1
    class ReportsController < ApplicationController
      around_action :with_tenant_context

      def show
        unless current_user.property_admin?
          render_error(code: "forbidden", message: "Property Admin access required.", status: :forbidden)
          return
        end

        period = params[:billing_period]
        bills_scope = Billing.where.not(status: %w[draft void])
        bills_scope = bills_scope.where(billing_period: period) if period.present?

        render_success(
          {
            property_id: current_property.id,
            property_name: current_property.name,
            occupancy_summary: {
              total_units: Unit.count,
              by_status: Unit.group(:occupancy_status).count,
              active_occupancies: Occupancy.active.count,
              closed_occupancies: Occupancy.where(status: "closed").count
            },
            billing_summary: {
              total_billed_paise: bills_scope.sum(:total_paise),
              total_collected_paise: bills_scope.sum(:paid_paise),
              total_outstanding_paise: bills_scope.sum(:outstanding_paise),
              by_status: bills_scope.group(:status).count
            },
            document_summary: {
              by_status: DocumentRequest.group(:status).count
            },
            payment_summary: {
              by_status: Payment.group(:status).count,
              verified_total_paise: Payment.where(status: "verified").sum(:amount_paise)
            }
          }
        )
      end
    end
  end
end
