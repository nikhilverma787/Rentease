class PolicyAcknowledgement < ApplicationRecord
  include TenantScoped

  belongs_to :policy_version
  belongs_to :occupancy
  belongs_to :user

  validates :acknowledged_at, presence: true
  validates :user_id, uniqueness: { scope: [ :policy_version_id, :occupancy_id ] }
end
