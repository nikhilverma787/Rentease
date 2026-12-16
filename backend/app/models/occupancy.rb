class Occupancy < ApplicationRecord
  include TenantScoped

  STATUSES = %w[pending active closed cancelled].freeze

  belongs_to :unit
  belongs_to :primary_resident, class_name: "User"
  belongs_to :transferred_from_occupancy, class_name: "Occupancy", optional: true
  belongs_to :created_by, class_name: "User", optional: true
  belongs_to :closed_by, class_name: "User", optional: true

  has_many :family_members, dependent: :restrict_with_error
  has_many :document_requests, dependent: :restrict_with_error
  has_many :policy_acknowledgements, dependent: :restrict_with_error
  has_many :billings, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error

  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :move_in_date, presence: true
  validate :unit_belongs_to_same_property
  validate :primary_resident_role
  validate :single_active_occupancy_per_unit

  scope :active, -> { where(status: "active") }

  private

  def unit_belongs_to_same_property
    return if unit.blank? || unit.property_id == property_id

    errors.add(:unit_id, "must belong to the same property")
  end

  def primary_resident_role
    return if primary_resident.blank? || primary_resident.primary_resident?

    errors.add(:primary_resident, "must have the primary_resident role")
  end

  def single_active_occupancy_per_unit
    return unless status == "active" && unit_id.present?

    conflict = Occupancy.where(unit_id: unit_id, status: "active").where.not(id: id).exists?
    errors.add(:unit_id, "already has an active occupancy") if conflict
  end
end
