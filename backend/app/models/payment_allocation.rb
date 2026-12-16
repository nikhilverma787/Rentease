class PaymentAllocation < ApplicationRecord
  include TenantScoped

  belongs_to :payment
  belongs_to :billing
  belongs_to :allocated_by, class_name: "User"

  validates :amount_paise, numericality: { only_integer: true, greater_than: 0 }
  validates :allocated_at, presence: true
  validates :billing_id, uniqueness: { scope: :payment_id }
end
