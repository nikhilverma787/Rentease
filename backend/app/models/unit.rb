class Unit < ApplicationRecord
  include TenantScoped

  UNIT_TYPES = %w[house flat apartment room commercial other].freeze
  OCCUPANCY_STATUSES = %w[available occupied reserved maintenance inactive].freeze

  belongs_to :building, optional: true
  has_many :occupancies, dependent: :restrict_with_error
  has_one :active_occupancy, -> { where(status: "active") }, class_name: "Occupancy"

  validates :unit_number, presence: true, length: { maximum: 60 }
  validates :unit_number, uniqueness: { scope: [ :property_id, :building_id ] }
  validates :unit_type, presence: true, inclusion: { in: UNIT_TYPES }
  validates :occupancy_status, presence: true, inclusion: { in: OCCUPANCY_STATUSES }
  validate :building_belongs_to_same_property

  private

  def building_belongs_to_same_property
    return if building.blank? || building.property_id == property_id

    errors.add(:building_id, "must belong to the same property")
  end
end
