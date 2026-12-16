module BillingServices
  class CreateBillService
    class Error < StandardError; end

    def self.call(**args)
      new(**args).call
    end

    def initialize(actor:, property:, occupancy:, billing_period:, due_date:, items:, discount_paise: 0, issue_date: nil, notes: nil, issue_now: false, request_id: nil, ip_address: nil)
      @actor = actor
      @property = property
      @occupancy = occupancy
      @billing_period = billing_period
      @due_date = due_date
      @items = Array(items)
      @discount_paise = discount_paise.to_i
      @issue_date = issue_date
      @notes = notes
      @issue_now = issue_now
      @request_id = request_id
      @ip_address = ip_address
    end

    def call
      raise Error, "Occupancy must belong to the active property." unless @occupancy.property_id == @property.id
      raise Error, "At least one billing item is required." if @items.empty?
      raise Error, "Discount cannot be negative." if @discount_paise.negative?

      computed_items = @items.map do |item|
        qty = item[:quantity].to_i
        unit_paise = item[:unit_amount_paise].to_i
        raise Error, "Item quantity must be positive." if qty <= 0
        raise Error, "Item unit amount cannot be negative." if unit_paise.negative?

        {
          description: item[:description].to_s.strip,
          category: item[:category].presence || "other",
          quantity: qty,
          unit_amount_paise: unit_paise,
          total_paise: qty * unit_paise
        }
      end

      subtotal = computed_items.sum { |i| i[:total_paise] }
      raise Error, "Discount cannot exceed subtotal." if @discount_paise > subtotal

      total = subtotal - @discount_paise
      billing = nil

      TenantContext.with_property(@property) do
        billing = Billing.create!(
          property: @property,
          occupancy: @occupancy,
          primary_resident: @occupancy.primary_resident,
          bill_number: generate_bill_number,
          billing_period: @billing_period,
          issue_date: @issue_date || (@issue_now ? Date.current : nil),
          due_date: @due_date,
          currency: "INR",
          subtotal_paise: subtotal,
          discount_paise: @discount_paise,
          adjustment_paise: 0,
          total_paise: total,
          paid_paise: 0,
          outstanding_paise: total,
          status: "draft",
          notes: @notes,
          created_by: @actor
        )

        computed_items.each do |item_attrs|
          billing.billing_items.create!(item_attrs.merge(property: @property))
        end

        AuditLogger.log!(
          actor: @actor,
          property_id: @property.id,
          action: "bill_created",
          resource_type: "Billing",
          resource_id: billing.id,
          request_id: @request_id,
          ip_address: @ip_address,
          metadata: { bill_number: billing.bill_number, total_paise: total }
        )
      end

      if @issue_now
        billing = BillingServices::IssueBillService.call(
          actor: @actor,
          billing: billing,
          issue_date: @issue_date || Date.current,
          request_id: @request_id,
          ip_address: @ip_address
        )
      end

      billing.reload
    end

    private

    def generate_bill_number
      prefix = "BILL-#{@property.code.upcase}-#{Date.current.strftime('%Y%m')}"
      seq = Billing.where(property_id: @property.id).count + 1
      loop do
        candidate = "#{prefix}-#{seq.to_s.rjust(4, '0')}"
        return candidate unless Billing.exists?(property_id: @property.id, bill_number: candidate)

        seq += 1
      end
    end
  end
end
