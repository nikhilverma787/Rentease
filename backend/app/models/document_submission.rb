class DocumentSubmission < ApplicationRecord
  include TenantScoped

  STATUSES = %w[submitted under_review approved rejected resubmission_required].freeze
  FORMAT_MIME_MAP = {
    "pdf" => [ "application/pdf" ],
    "jpg" => [ "image/jpeg" ],
    "jpeg" => [ "image/jpeg" ],
    "png" => [ "image/png" ],
    "webp" => [ "image/webp" ]
  }.freeze

  belongs_to :document_request
  belongs_to :uploaded_by, class_name: "User"
  has_many :document_reviews, -> { order(reviewed_at: :desc) }, dependent: :restrict_with_error

  has_one_attached :file

  validates :version_number, presence: true, numericality: { greater_than: 0 }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :original_filename, presence: true
  validates :content_type, presence: true
  validates :byte_size, presence: true, numericality: { greater_than: 0 }
  validates :submitted_at, presence: true
  validate :file_must_be_attached_and_valid

  def self.allowed_mimes_for(formats)
    Array(formats).flat_map { |fmt| FORMAT_MIME_MAP[fmt.to_s.downcase] || [] }.uniq
  end

  private

  def file_must_be_attached_and_valid
    unless file.attached?
      errors.add(:file, "must be attached")
      return
    end

    req = document_request&.document_requirement
    return unless req

    if file.blob.byte_size > req.max_file_size_bytes
      errors.add(:file, "exceeds maximum allowed size of #{req.max_file_size_bytes} bytes")
    end

    allowed_mimes = self.class.allowed_mimes_for(req.allowed_formats)
    unless allowed_mimes.include?(file.blob.content_type)
      errors.add(:file, "content type #{file.blob.content_type} is not allowed")
    end
  end
end
