class DocumentRequirement < ApplicationRecord
  include TenantScoped

  TARGET_TYPES = %w[primary_resident family_member household].freeze
  STATUSES = %w[active inactive archived].freeze
  SAFE_FORMATS = %w[pdf jpg jpeg png webp].freeze

  belongs_to :created_by, class_name: "User", optional: true
  has_many :document_requests, dependent: :restrict_with_error

  validates :name, presence: true, length: { maximum: 150 }
  validates :target_type, presence: true, inclusion: { in: TARGET_TYPES }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :applicable_occupancy_status, inclusion: { in: %w[active pending any] }
  validates :max_file_size_bytes, numericality: { greater_than: 0, less_than_or_equal_to: 25.megabytes }
  validates :renewal_interval_days, numericality: { greater_than: 0 }, allow_nil: true
  validate :allowed_formats_must_be_safe

  scope :active, -> { where(status: "active") }

  def applies_to_occupancy?(occupancy)
    return false unless occupancy.status == applicable_occupancy_status || applicable_occupancy_status == "any"
    if applicable_unit_ids.present? && !applicable_unit_ids.map(&:to_i).include?(occupancy.unit_id)
      return false
    end
    if applicable_unit_types.present? && !applicable_unit_types.include?(occupancy.unit.unit_type)
      return false
    end

    true
  end

  private

  def allowed_formats_must_be_safe
    formats = Array(allowed_formats).map(&:to_s).map(&:downcase)
    if formats.empty?
      errors.add(:allowed_formats, "must include at least one format")
      return
    end
    invalid = formats - SAFE_FORMATS
    errors.add(:allowed_formats, "contains unsupported or unsafe formats: #{invalid.join(', ')}") if invalid.any?
  end
end
