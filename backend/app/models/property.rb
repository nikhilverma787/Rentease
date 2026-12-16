class Property < ApplicationRecord
  PROPERTY_TYPES = %w[apartment_complex independent_houses mixed pg_hostel].freeze
  STATUSES = %w[active inactive archived].freeze

  belongs_to :created_by, class_name: "User", optional: true
  has_many :property_admins, dependent: :destroy
  has_many :admins, -> { where(property_admins: { active: true }) }, through: :property_admins, source: :user
  has_many :buildings, dependent: :destroy
  has_many :units, dependent: :destroy
  has_many :occupancies, dependent: :destroy
  has_many :document_requirements, dependent: :destroy
  has_many :policies, dependent: :destroy
  has_many :billings, dependent: :destroy
  has_many :payment_methods, dependent: :destroy
  has_many :payments, dependent: :destroy

  validates :name, presence: true, length: { maximum: 150 }
  validates :code, presence: true, uniqueness: true, length: { maximum: 40 }
  validates :property_type, presence: true, inclusion: { in: PROPERTY_TYPES }
  validates :status, presence: true, inclusion: { in: STATUSES }
end
