module Api
  module V1
    class DashboardsController < ApplicationController
      around_action :with_tenant_context

      def show
        if current_user.property_admin?
          render_success(property_admin_dashboard)
        elsif current_user.primary_resident?
          render_success(resident_dashboard)
        else
          render_error(code: "forbidden", message: "Unsupported dashboard role.", status: :forbidden)
        end
      end

      private

      def property_admin_dashboard
        units = Unit.all
        active_occupancies = Occupancy.active
        pending_doc_reviews = DocumentRequest.where(status: %w[submitted under_review]).count
        issued_bills = Billing.where(status: %w[issued partially_paid overdue])
        overdue_bills_count = issued_bills.where("due_date < ? AND outstanding_paise > 0", Date.current).count
        pending_payments = Payment.where(status: %w[submitted under_review]).count
        recent_activities = AuditLog.where(property_id: current_property.id).order(created_at: :desc).limit(15)

        {
          role: "property_admin",
          property: {
            id: current_property.id,
            name: current_property.name,
            code: current_property.code
          },
          metrics: {
            total_units: units.count,
            occupied_units: units.where(occupancy_status: "occupied").count,
            available_units: units.where(occupancy_status: "available").count,
            active_households: active_occupancies.count,
            pending_document_reviews: pending_doc_reviews,
            outstanding_bills_count: issued_bills.where("outstanding_paise > 0").count,
            outstanding_total_paise: issued_bills.sum(:outstanding_paise),
            overdue_bills_count: overdue_bills_count,
            payments_awaiting_verification: pending_payments
          },
          recent_activities: recent_activities.map do |log|
            {
              id: log.id,
              action: log.action,
              resource_type: log.resource_type,
              resource_id: log.resource_id,
              actor_role: log.actor_role,
              metadata: log.metadata,
              created_at: log.created_at.iso8601
            }
          end
        }
      end

      def resident_dashboard
        occ = current_occupancy
        family_members = occ.family_members.active.order(:id)
        doc_requests = occ.document_requests.includes(:document_requirement)
        published_policies = Policy.where(status: "published").includes(:current_version)
        acked_version_ids = PolicyAcknowledgement.where(occupancy_id: occ.id, user_id: current_user.id).pluck(:policy_version_id)
        bills = occ.billings.where.not(status: %w[draft void]).order(due_date: :asc)
        payments = occ.payments.order(created_at: :desc).limit(10)
        notifications = current_user.notifications.recent.limit(10)

        {
          role: "primary_resident",
          occupancy: {
            id: occ.id,
            status: occ.status,
            move_in_date: occ.move_in_date.iso8601,
            move_out_date: occ.move_out_date&.iso8601,
            property_name: current_property.name,
            unit_number: occ.unit.unit_number,
            unit_type: occ.unit.unit_type,
            building_name: occ.unit.building&.name
          },
          metrics: {
            family_members_count: family_members.count,
            pending_documents_count: doc_requests.where(status: %w[pending rejected resubmission_required]).count,
            submitted_documents_count: doc_requests.where(status: %w[submitted under_review]).count,
            unacknowledged_policies_count: published_policies.count { |p| p.requires_acknowledgement && p.current_version && !acked_version_ids.include?(p.current_version.id) },
            outstanding_bills_count: bills.where("outstanding_paise > 0").count,
            outstanding_total_paise: bills.sum(:outstanding_paise),
            pending_payments_count: payments.where(status: %w[submitted under_review]).count
          },
          household_members: family_members.map { |fm| { id: fm.id, full_name: fm.full_name, relationship: fm.relationship } },
          document_requests: doc_requests.limit(10).map { |dr| { id: dr.id, name: dr.document_requirement.name, status: dr.status, due_date: dr.due_date&.iso8601 } },
          latest_policies: published_policies.limit(5).map do |p|
            {
              id: p.id,
              title: p.title,
              version_number: p.current_version&.version_number,
              effective_date: p.current_version&.effective_date&.iso8601,
              acknowledged: p.current_version ? acked_version_ids.include?(p.current_version.id) : false
            }
          end,
          outstanding_bills: bills.where("outstanding_paise > 0").map do |b|
            {
              id: b.id,
              bill_number: b.bill_number,
              billing_period: b.billing_period,
              due_date: b.due_date.iso8601,
              outstanding_paise: b.outstanding_paise,
              status: b.display_status
            }
          end,
          recent_payments: payments.map { |pay| { id: pay.id, amount_paise: pay.amount_paise, status: pay.status, transaction_reference: pay.transaction_reference, payment_date: pay.payment_date.iso8601 } },
          recent_notifications: notifications.map { |n| { id: n.id, title: n.title, body: n.body, read_at: n.read_at&.iso8601, created_at: n.created_at.iso8601 } }
        }
      end
    end
  end
end
