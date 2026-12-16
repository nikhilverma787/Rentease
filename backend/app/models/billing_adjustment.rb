class BillingAdjustment < ApplicationRecord
  include TenantScoped

  belongs_to :billing
  belongs_to :created_by, class_name: "User"

  validates :amount_paise, numericality: { only_integer: true, other_than: 0 }
  validates :reason, presence: true
end
