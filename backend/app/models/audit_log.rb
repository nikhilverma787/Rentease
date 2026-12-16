class AuditLog < ApplicationRecord
  belongs_to :actor, class_name: "User", optional: true
  belongs_to :property, optional: true

  validates :action, presence: true
  validates :resource_type, presence: true
  validates :created_at, presence: true
end
