module BillingServices
  class CalculateBalanceService
    def self.recalculate!(billing)
      billing.lock!
      verified_paid = billing.payment_allocations.sum(:amount_paise)
      new_total = [ billing.subtotal_paise - billing.discount_paise + billing.adjustment_paise, 0 ].max
      outstanding = [ new_total - verified_paid, 0 ].max

      next_status = if billing.status == "void"
        "void"
      elsif billing.status == "draft"
        "draft"
      elsif outstanding.zero?
        "paid"
      elsif verified_paid.positive?
        "partially_paid"
      else
        "issued"
      end

      billing.update!(
        total_paise: new_total,
        paid_paise: verified_paid,
        outstanding_paise: outstanding,
        status: next_status
      )
      billing
    end
  end
end
