module Api
  module V1
    class PaymentsController < ApplicationController
      around_action :with_tenant_context

      def index
        payments = policy_scope(Payment)
          .includes(:billing, :payment_method, :submitted_by, occupancy: :unit)
          .order(created_at: :desc)
        payments = payments.where(status: params[:status]) if params[:status].present?
        payments = payments.where(billing_id: params[:billing_id]) if params[:billing_id].present?

        render_success(payments.map { |p| serialize_payment(p) })
      end

      def show
        payment = policy_scope(Payment).includes(:billing, :payment_method, :submitted_by, occupancy: :unit).find(params[:id])
        authorize payment
        render_success(serialize_payment(payment))
      end

      def create
        pay_params = params.require(:payment).permit(
          :billing_id, :payment_method_id, :amount_paise, :transaction_reference, :payment_date, :resident_notes, :evidence
        )

        billing = policy_scope(Billing).find(pay_params.require(:billing_id))
        authorize Payment.new(property: current_property, occupancy: billing.occupancy, billing: billing, submitted_by: current_user)

        payment = Payments::SubmitPaymentService.call(
          actor: current_user,
          billing: billing,
          amount_paise: pay_params.require(:amount_paise).to_i,
          transaction_reference: pay_params.require(:transaction_reference),
          payment_date: Date.parse(pay_params.require(:payment_date).to_s),
          payment_method_id: pay_params[:payment_method_id],
          resident_notes: pay_params[:resident_notes],
          evidence: pay_params[:evidence],
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_payment(payment.reload), status: :created)
      rescue Payments::SubmitPaymentService::Error => e
        render_error(code: "payment_submission_failed", message: e.message, status: :unprocessable_entity)
      end

      def verify
        payment = policy_scope(Payment).find(params[:id])
        authorize payment, :verify?

        verified = Payments::VerifyPaymentService.call(
          actor: current_user,
          payment: payment,
          allocated_amount_paise: params[:allocated_amount_paise],
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_payment(verified))
      rescue Payments::VerifyPaymentService::Error => e
        render_error(code: "payment_verification_failed", message: e.message, status: :unprocessable_entity)
      end

      def reject
        payment = policy_scope(Payment).find(params[:id])
        authorize payment, :reject?

        rejected = Payments::RejectPaymentService.call(
          actor: current_user,
          payment: payment,
          reason: params[:reason],
          request_id: request.request_id,
          ip_address: request.remote_ip
        )

        render_success(serialize_payment(rejected))
      rescue Payments::RejectPaymentService::Error => e
        render_error(code: "payment_rejection_failed", message: e.message, status: :unprocessable_entity)
      end

      def evidence
        payment = policy_scope(Payment).find(params[:id])
        authorize payment, :evidence?

        unless payment.evidence.attached?
          render_error(code: "not_found", message: "No payment evidence uploaded.", status: :not_found)
          return
        end

        send_data payment.evidence.download,
          filename: payment.evidence.filename.to_s,
          type: payment.evidence.content_type,
          disposition: "inline"
      end

      private

      def serialize_payment(p)
        {
          id: p.id,
          property_id: p.property_id,
          occupancy_id: p.occupancy_id,
          unit_number: p.occupancy.unit.unit_number,
          billing_id: p.billing_id,
          bill_number: p.billing.bill_number,
          bill_outstanding_paise: p.billing.outstanding_paise,
          payment_method_id: p.payment_method_id,
          payment_method_name: p.payment_method&.display_name,
          submitted_by_id: p.submitted_by_id,
          submitted_by_name: p.submitted_by.full_name,
          amount_paise: p.amount_paise,
          transaction_reference: p.transaction_reference,
          payment_date: p.payment_date.iso8601,
          status: p.status,
          resident_notes: p.resident_notes,
          rejection_reason: p.rejection_reason,
          verified_at: p.verified_at&.iso8601,
          rejected_at: p.rejected_at&.iso8601,
          has_evidence: p.evidence.attached?,
          evidence_path: p.evidence.attached? ? "/api/v1/payments/#{p.id}/evidence?property_id=#{p.property_id}" : nil,
          created_at: p.created_at.iso8601
        }
      end
    end
  end
end
