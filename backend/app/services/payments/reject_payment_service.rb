module Payments
  class RejectPaymentService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, payment:, reason:, request_id: nil, ip_address: nil)
      @actor = actor
      @payment = payment
      @reason = reason.to_s.strip
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Rejection reason is required." if @reason.blank?

      property = @payment.property

      TenantContext.with_property(property) do
        @payment.lock!
        raise Error, "Payment has already been #{@payment.status}." unless %w[submitted under_review].include?(@payment.status)

        @payment.update!(
          status: "rejected",
          rejection_reason: @reason,
          rejected_by: @actor,
          rejected_at: Time.current
        )

        AuditLogger.log!(
          actor: @actor,
          property_id: property.id,
          action: "payment_rejected",
          resource_type: "Payment",
          resource_id: @payment.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: { billing_id: @payment.billing_id, reason: @reason }
        )
      end

      Notifications::DispatchService.notify!(
        user: @payment.submitted_by,
        property: property,
        event_type: "payment_rejected",
        title: "Payment Rejected — #{@payment.billing.bill_number}",
        body: "Your payment (Ref: #{@payment.transaction_reference}) was rejected: #{@reason}",
        idempotency_key: "payment_rejected:#{@payment.id}"
      )

      @payment.reload
    end
  end
end
