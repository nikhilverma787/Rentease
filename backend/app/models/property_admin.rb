class PropertyAdmin < ApplicationRecord
  belongs_to :user
  belongs_to :property
  belongs_to :assigned_by, class_name: "User", optional: true

  validates :assigned_at, presence: true
  validate :user_must_be_property_admin

  scope :active, -> { where(active: true) }

  private

  def user_must_be_property_admin
    return if user.blank? || user.property_admin?

    errors.add(:user, "must have the property_admin role")
  end
end
