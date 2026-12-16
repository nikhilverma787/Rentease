class FamilyMember < ApplicationRecord
  include TenantScoped

  belongs_to :occupancy
  belongs_to :primary_resident, class_name: "User"
  has_many :document_requests, foreign_key: :target_family_member_id, dependent: :restrict_with_error

  validates :full_name, presence: true, length: { maximum: 150 }
  validates :relationship, presence: true, length: { maximum: 80 }
  validate :occupancy_belongs_to_same_property

  scope :active, -> { where(active: true) }

  private

  def occupancy_belongs_to_same_property
    return if occupancy.blank? || occupancy.property_id == property_id

    errors.add(:occupancy_id, "must belong to the same property")
  end
end
