module Payments
  class VerifyPaymentService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, payment:, allocated_amount_paise: nil, request_id: nil, ip_address: nil)
      @actor = actor
      @payment = payment
      @allocated_amount_paise = allocated_amount_paise
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      property = @payment.property
      billing = @payment.billing

      TenantContext.with_property(property) do
        @payment.lock!
        billing.lock!

        raise Error, "Payment has already been #{@payment.status}." unless %w[submitted under_review].include?(@payment.status)
        raise Error, "Cannot verify payment on a #{billing.status} bill." unless %w[issued partially_paid overdue].include?(billing.status)

        allocation_amount = (@allocated_amount_paise.presence || @payment.amount_paise).to_i
        raise Error, "Allocated amount must be positive." if allocation_amount <= 0
        raise Error, "Allocated amount cannot exceed payment amount." if allocation_amount > @payment.amount_paise
        raise Error, "Allocated amount exceeds bill outstanding balance." if allocation_amount > billing.outstanding_paise

        if PaymentAllocation.exists?(payment_id: @payment.id, billing_id: billing.id)
          raise Error, "Payment is already allocated to this bill."
        end

        PaymentAllocation.create!(
          property: property,
          payment: @payment,
          billing: billing,
          amount_paise: allocation_amount,
          allocated_by: @actor,
          allocated_at: Time.current
        )

        @payment.update!(
          status: "verified",
          verified_by: @actor,
          verified_at: Time.current
        )

        BillingServices::CalculateBalanceService.recalculate!(billing)

        AuditLogger.log!(
          actor: @actor,
          property_id: property.id,
          action: "payment_verified",
          resource_type: "Payment",
          resource_id: @payment.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: {
            billing_id: billing.id,
            allocated_amount_paise: allocation_amount,
            bill_outstanding_paise: billing.reload.outstanding_paise,
            bill_status: billing.status
          }
        )
      end

      Notifications::DispatchService.notify!(
        user: @payment.submitted_by,
        property: property,
        event_type: "payment_verified",
        title: "Payment Verified — #{billing.bill_number}",
        body: "Your payment of ₹#{format('%.2f', @payment.amount_paise / 100.0)} (Ref: #{@payment.transaction_reference}) has been verified.",
        idempotency_key: "payment_verified:#{@payment.id}"
      )

      @payment.reload
    end
  end
end
