class BillingItem < ApplicationRecord
  include TenantScoped

  belongs_to :billing

  validates :description, presence: true, length: { maximum: 200 }
  validates :category, presence: true, length: { maximum: 60 }
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :unit_amount_paise, :total_paise, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  before_validation :compute_total_paise

  private

  def compute_total_paise
    return if quantity.blank? || unit_amount_paise.blank?

    self.total_paise = quantity.to_i * unit_amount_paise.to_i
  end
end
