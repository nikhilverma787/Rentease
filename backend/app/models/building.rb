class Building < ApplicationRecord
  include TenantScoped

  STATUSES = %w[active inactive archived].freeze

  has_many :units, dependent: :nullify

  validates :name, presence: true, length: { maximum: 120 }, uniqueness: { scope: :property_id }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :floors_count, numericality: { greater_than: 0 }, allow_nil: true
end
