class Policy < ApplicationRecord
  include TenantScoped

  STATUSES = %w[draft published archived].freeze

  belongs_to :created_by, class_name: "User", optional: true
  belongs_to :current_version, class_name: "PolicyVersion", optional: true
  has_many :policy_versions, -> { order(version_number: :desc) }, dependent: :destroy

  validates :title, presence: true, length: { maximum: 180 }
  validates :category, presence: true, length: { maximum: 80 }
  validates :status, presence: true, inclusion: { in: STATUSES }
end
