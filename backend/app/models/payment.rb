class Payment < ApplicationRecord
  include TenantScoped

  STATUSES = %w[submitted under_review verified rejected cancelled].freeze

  belongs_to :occupancy
  belongs_to :billing
  belongs_to :payment_method, optional: true
  belongs_to :submitted_by, class_name: "User"
  belongs_to :verified_by, class_name: "User", optional: true
  belongs_to :rejected_by, class_name: "User", optional: true

  has_many :payment_allocations, dependent: :restrict_with_error
  has_one_attached :evidence

  validates :amount_paise, numericality: { only_integer: true, greater_than: 0 }
  validates :transaction_reference, presence: true, length: { maximum: 150 }
  validates :payment_date, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validate :evidence_must_be_safe_file

  private

  def evidence_must_be_safe_file
    return unless evidence.attached?

    allowed = %w[application/pdf image/jpeg image/png image/webp]
    errors.add(:evidence, "must be PDF, JPEG, PNG, or WebP") unless allowed.include?(evidence.blob.content_type)
    errors.add(:evidence, "must be under 5 MB") if evidence.blob.byte_size > 5.megabytes
  end
end
