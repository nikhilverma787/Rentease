module Payments
  class SubmitPaymentService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, billing:, amount_paise:, transaction_reference:, payment_date:, payment_method_id: nil, resident_notes: nil, evidence: nil, request_id: nil, ip_address: nil)
      @actor = actor
      @billing = billing
      @amount_paise = amount_paise.to_i
      @transaction_reference = transaction_reference.to_s.strip
      @payment_date = payment_date
      @payment_method_id = payment_method_id
      @resident_notes = resident_notes
      @evidence = evidence
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Cannot submit payment for a draft, void, or fully paid bill." unless %w[issued partially_paid overdue].include?(@billing.status)
      raise Error, "Bill has no outstanding balance." if @billing.outstanding_paise <= 0
      raise Error, "Payment amount must be greater than zero." if @amount_paise <= 0
      raise Error, "Transaction reference is required." if @transaction_reference.blank?

      property = @billing.property
      payment = nil

      TenantContext.with_property(property) do
        payment_method = if @payment_method_id.present?
          PaymentMethod.find_by!(id: @payment_method_id, property_id: property.id)
        end

        payment = Payment.new(
          property: property,
          occupancy: @billing.occupancy,
          billing: @billing,
          payment_method: payment_method,
          submitted_by: @actor,
          amount_paise: @amount_paise,
          transaction_reference: @transaction_reference,
          payment_date: @payment_date,
          status: "submitted",
          resident_notes: @resident_notes
        )

        if @evidence.present?
          io = @evidence.respond_to?(:tempfile) ? @evidence.tempfile : @evidence
          io.rewind if io.respond_to?(:rewind)
          filename = @evidence.respond_to?(:original_filename) ? @evidence.original_filename : "evidence"
          detected_mime = Marcel::MimeType.for(io, name: filename)
          io.rewind if io.respond_to?(:rewind)
          payment.evidence.attach(io: io, filename: filename, content_type: detected_mime)
        end

        payment.save!

        AuditLogger.log!(
          actor: @actor,
          property_id: property.id,
          action: "payment_submitted",
          resource_type: "Payment",
          resource_id: payment.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: { billing_id: @billing.id, amount_paise: @amount_paise, transaction_reference: @transaction_reference }
        )
      end

      property.admins.each do |admin|
        Notifications::DispatchService.notify!(
          user: admin,
          property: property,
          event_type: "payment_submitted",
          title: "Payment Submitted for #{@billing.bill_number}",
          body: "#{@actor.full_name} submitted a payment of ₹#{format('%.2f', @amount_paise / 100.0)} (Ref: #{@transaction_reference}).",
          idempotency_key: "payment_submitted:#{payment.id}:admin:#{admin.id}"
        )
      end

      payment
    end
  end
end
