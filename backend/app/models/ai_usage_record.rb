class AiUsageRecord < ApplicationRecord
  belongs_to :user
  belongs_to :property, optional: true

  validates :provider, presence: true
  validates :model, presence: true
  validates :status, presence: true
end
