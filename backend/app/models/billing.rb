class Billing < ApplicationRecord
  include TenantScoped

  STATUSES = %w[draft issued partially_paid paid overdue void].freeze

  belongs_to :occupancy
  belongs_to :primary_resident, class_name: "User"
  belongs_to :created_by, class_name: "User", optional: true

  has_many :billing_items, dependent: :destroy
  has_many :billing_adjustments, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error
  has_many :payment_allocations, dependent: :restrict_with_error

  validates :bill_number, presence: true, uniqueness: { scope: :property_id }
  validates :billing_period, presence: true
  validates :due_date, presence: true
  validates :currency, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :subtotal_paise, :discount_paise, :total_paise, :paid_paise, :outstanding_paise,
    numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def immutable_snapshot?
    status != "draft"
  end

  def derived_overdue?
    %w[issued partially_paid overdue].include?(status) && outstanding_paise.positive? && due_date < Date.current
  end

  def display_status
    derived_overdue? ? "overdue" : status
  end
end
