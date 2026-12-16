module BillingServices
  class IssueBillService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, billing:, issue_date: Date.current, request_id: nil, ip_address: nil)
      @actor = actor
      @billing = billing
      @issue_date = issue_date || Date.current
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Only draft bills can be issued." unless @billing.status == "draft"
      raise Error, "Cannot issue a bill without line items." if @billing.billing_items.empty?

      TenantContext.with_property(@billing.property) do
        @billing.lock!
        subtotal = @billing.billing_items.sum(:total_paise)
        total = [ subtotal - @billing.discount_paise, 0 ].max
        next_status = total.zero? ? "paid" : "issued"

        @billing.update!(
          subtotal_paise: subtotal,
          total_paise: total,
          outstanding_paise: total,
          issue_date: @issue_date,
          issued_at: Time.current,
          status: next_status
        )

        AuditLogger.log!(
          actor: @actor,
          property_id: @billing.property_id,
          action: "bill_issued",
          resource_type: "Billing",
          resource_id: @billing.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: { bill_number: @billing.bill_number, total_paise: total, due_date: @billing.due_date.to_s }
        )
      end

      Notifications::DispatchService.notify!(
        user: @billing.primary_resident,
        property: @billing.property,
        event_type: "bill_issued",
        title: "New Bill Issued: #{@billing.bill_number}",
        body: "Bill #{@billing.bill_number} for #{@billing.billing_period} (₹#{format('%.2f', @billing.total_paise / 100.0)}) is due on #{@billing.due_date}.",
        idempotency_key: "bill_issued:#{@billing.id}"
      )

      @billing
    end
  end
end
