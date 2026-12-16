class DocumentRequest < ApplicationRecord
  include TenantScoped

  TARGET_TYPES = %w[primary_resident family_member household].freeze
  STATUSES = %w[pending submitted under_review approved rejected resubmission_required expired waived].freeze

  belongs_to :document_requirement
  belongs_to :occupancy
  belongs_to :target_user, class_name: "User", optional: true
  belongs_to :target_family_member, class_name: "FamilyMember", optional: true

  has_many :document_submissions, -> { order(version_number: :desc) }, dependent: :restrict_with_error

  validates :target_type, presence: true, inclusion: { in: TARGET_TYPES }
  validates :status, presence: true, inclusion: { in: STATUSES }

  def latest_submission
    document_submissions.first
  end
end
