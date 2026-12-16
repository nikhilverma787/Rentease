class PolicyVersion < ApplicationRecord
  include TenantScoped

  belongs_to :policy
  belongs_to :published_by, class_name: "User", optional: true
  has_many :policy_acknowledgements, dependent: :restrict_with_error

  validates :version_number, presence: true, numericality: { greater_than: 0 }, uniqueness: { scope: :policy_id }
  validates :title, presence: true
  validates :body, presence: true
  validates :effective_date, presence: true
end
