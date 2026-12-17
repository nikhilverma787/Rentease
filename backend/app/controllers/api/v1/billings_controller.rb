module Api
  module V1
    class BillingsController < ApplicationController
      around_action :with_tenant_context

      def index
        bills = policy_scope(Billing)
          .includes(:billing_items, :billing_adjustments, :primary_resident, occupancy: :unit)
          .order(created_at: :desc)
        bills = bills.where(occupancy_id: params[:occupancy_id]) if params[:occupancy_id].present?
        bills = bills.where(status: params[:status]) if params[:status].present?
        bills = bills.where(billing_period: params[:billing_period]) if params[:billing_period].present?

        render_success(bills.map { |b| serialize_billing(b) })
      end

      def show
        bill = policy_scope(Billing)
          .includes(:billing_items, :billing_adjustments, :primary_resident, occupancy: :unit, payment_allocations: :payment)
          .find(params[:id])
        authorize bill
        render_success(serialize_billing(bill, include_allocations: true))
      end

      def create
        bill_params = params.require(:billing).permit(
          :occupancy_id, :billing_period, :due_date, :issue_date, :discount_paise, :notes, :issue_now,
          items: %i[description category quantity unit_amount_paise]
        )

        occupancy = policy_scope(Occupancy).find(bill_params.require(:occupancy_id))
        authorize Billing.new(property: current_property, occupancy: occupancy)

        billing = BillingServices::CreateBillService.call(
          actor: current_user,
          property: current_property,
          occupancy: occupancy,
          billing_period: bill_params.require(:billing_period),
          due_date: Date.parse(bill_params.require(:due_date).to_s),
          issue_date: bill_params[:issue_date].present? ? Date.parse(bill_params[:issue_date].to_s) : nil,
          items: Array(bill_params[:items]).map(&:to_h).map(&:symbolize_keys),
          discount_paise: bill_params[:discount_paise].to_i,
          notes: bill_params[:notes],
          issue_now: ActiveModel::Type::Boolean.new.cast(bill_params[:issue_now]),
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_billing(billing), status: :created)
      rescue BillingServices::CreateBillService::Error => e
        render_error(code: "billing_creation_failed", message: e.message, status: :unprocessable_entity)
      end

      def issue
        bill = policy_scope(Billing).find(params[:id])
        authorize bill, :issue?

        issued = BillingServices::IssueBillService.call(
          actor: current_user,
          billing: bill,
          issue_date: params[:issue_date].present? ? Date.parse(params[:issue_date].to_s) : Date.current,
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_billing(issued))
      rescue BillingServices::IssueBillService::Error => e
        render_error(code: "billing_issue_failed", message: e.message, status: :unprocessable_entity)
      end

      def adjust
        bill = policy_scope(Billing).find(params[:id])
        authorize bill, :adjust?

        if %w[draft void].include?(bill.status)
          render_error(code: "invalid_bill_state", message: "Adjustments only apply to issued bills.", status: :unprocessable_entity)
          return
        end

        adj_params = params.require(:adjustment).permit(:amount_paise, :reason)
        amount_paise = adj_params.require(:amount_paise).to_i
        validation_error = nil

        ActiveRecord::Base.transaction do
          bill.lock!
          projected_total = bill.subtotal_paise - bill.discount_paise + bill.adjustment_paise + amount_paise
          if projected_total.negative?
            validation_error = [ "invalid_adjustment", "Adjustment would reduce bill total below zero." ]
            raise ActiveRecord::Rollback
          end
          if projected_total < bill.paid_paise
            validation_error = [ "invalid_adjustment", "Adjustment would reduce total below already verified payments." ]
            raise ActiveRecord::Rollback
          end

          bill.billing_adjustments.create!(
            property: current_property,
            amount_paise: amount_paise,
            reason: adj_params.require(:reason),
            created_by: current_user
          )
          bill.update!(adjustment_paise: bill.adjustment_paise + amount_paise)
          BillingServices::CalculateBalanceService.recalculate!(bill)

          AuditLogger.log!(
            actor: current_user,
            property_id: current_property.id,
            action: "bill_adjusted",
            resource_type: "Billing",
            resource_id: bill.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { amount_paise: amount_paise, reason: adj_params[:reason] }
          )
        end

        if validation_error
          render_error(code: validation_error[0], message: validation_error[1], status: :unprocessable_entity)
          return
        end

        render_success(serialize_billing(bill.reload))
      end

      def void
        bill = policy_scope(Billing).find(params[:id])
        authorize bill, :void?

        reason = params.require(:reason)
        validation_error = nil

        ActiveRecord::Base.transaction do
          bill.lock!
          if bill.status == "void"
            validation_error = [ "invalid_bill_state", "Bill is already void." ]
            raise ActiveRecord::Rollback
          end
          if bill.paid_paise.positive?
            validation_error = [ "cannot_void_paid_bill", "Cannot void a bill that has verified payments." ]
            raise ActiveRecord::Rollback
          end

          bill.update!(status: "void", voided_at: Time.current, void_reason: reason, outstanding_paise: 0)
          AuditLogger.log!(
            actor: current_user,
            property_id: current_property.id,
            action: "bill_voided",
            resource_type: "Billing",
            resource_id: bill.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { reason: reason }
          )
        end

        if validation_error
          render_error(code: validation_error[0], message: validation_error[1], status: :unprocessable_entity)
          return
        end

        render_success(serialize_billing(bill.reload))
      end

      private

      def serialize_billing(b, include_allocations: false)
        payload = {
          id: b.id,
          property_id: b.property_id,
          occupancy_id: b.occupancy_id,
          unit_number: b.occupancy.unit.unit_number,
          primary_resident_id: b.primary_resident_id,
          primary_resident_name: b.primary_resident.full_name,
          bill_number: b.bill_number,
          billing_period: b.billing_period,
          issue_date: b.issue_date&.iso8601,
          due_date: b.due_date.iso8601,
          currency: b.currency,
          subtotal_paise: b.subtotal_paise,
          discount_paise: b.discount_paise,
          adjustment_paise: b.adjustment_paise,
          total_paise: b.total_paise,
          paid_paise: b.paid_paise,
          outstanding_paise: b.outstanding_paise,
          status: b.display_status,
          raw_status: b.status,
          notes: b.notes,
          void_reason: b.void_reason,
          items: b.billing_items.map do |i|
            {
              id: i.id,
              description: i.description,
              category: i.category,
              quantity: i.quantity,
              unit_amount_paise: i.unit_amount_paise,
              total_paise: i.total_paise
            }
          end,
          adjustments: b.billing_adjustments.map do |a|
            {
              id: a.id,
              amount_paise: a.amount_paise,
              reason: a.reason,
              created_at: a.created_at.iso8601
            }
          end,
          created_at: b.created_at.iso8601
        }

        if include_allocations
          payload[:allocations] = b.payment_allocations.map do |pa|
            {
              id: pa.id,
              payment_id: pa.payment_id,
              transaction_reference: pa.payment.transaction_reference,
              amount_paise: pa.amount_paise,
              allocated_at: pa.allocated_at.iso8601
            }
          end
        end

        payload
      end
    end
  end
end
