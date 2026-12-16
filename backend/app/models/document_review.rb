class DocumentReview < ApplicationRecord
  include TenantScoped

  DECISIONS = %w[approved rejected resubmission_required].freeze

  belongs_to :document_submission
  belongs_to :reviewer, class_name: "User"

  validates :decision, presence: true, inclusion: { in: DECISIONS }
  validates :reviewed_at, presence: true
  validates :reason, presence: true, if: -> { %w[rejected resubmission_required].include?(decision) }
end
