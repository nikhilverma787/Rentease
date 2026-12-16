class PaymentMethod < ApplicationRecord
  include TenantScoped

  METHOD_TYPES = %w[upi bank_transfer cash cheque other].freeze

  has_many :payments, dependent: :nullify
  has_one_attached :qr_code

  validates :method_type, presence: true, inclusion: { in: METHOD_TYPES }
  validates :display_name, presence: true, length: { maximum: 120 }
  validate :qr_code_must_be_safe_image

  scope :active, -> { where(active: true) }

  private

  def qr_code_must_be_safe_image
    return unless qr_code.attached?

    allowed = %w[image/png image/jpeg image/webp]
    errors.add(:qr_code, "must be PNG, JPEG, or WebP") unless allowed.include?(qr_code.blob.content_type)
    errors.add(:qr_code, "must be under 2 MB") if qr_code.blob.byte_size > 2.megabytes
  end
end
