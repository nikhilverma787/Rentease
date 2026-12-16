class User < ApplicationRecord
  ROLES = %w[super_admin property_admin primary_resident].freeze
  STATUSES = %w[pending_activation active suspended deactivated].freeze
  RESET_TOKEN_TTL = 1.hour

  has_secure_password

  has_many :property_admins, dependent: :destroy
  has_many :managed_properties, -> { where(property_admins: { active: true }) }, through: :property_admins, source: :property
  has_many :invitations, dependent: :destroy
  has_one :resident_profile, dependent: :destroy
  has_many :occupancies, foreign_key: :primary_resident_id, dependent: :restrict_with_error
  has_many :notifications, dependent: :destroy
  has_many :notification_preferences, dependent: :destroy

  before_validation :normalize_email

  validates :email, presence: true, uniqueness: { case_sensitive: false }, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :full_name, presence: true, length: { maximum: 150 }
  validates :role, presence: true, inclusion: { in: ROLES }
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :password, length: { minimum: 8 }, if: -> { password.present? }

  scope :active, -> { where(status: "active") }

  def super_admin?
    role == "super_admin"
  end

  def property_admin?
    role == "property_admin"
  end

  def primary_resident?
    role == "primary_resident"
  end

  def active_for_authentication?
    status == "active"
  end

  def active_occupancies
    occupancies.where(status: "active")
  end

  def generate_password_reset_token!
    raw_token = SecureRandom.urlsafe_base64(32)
    digest = Digest::SHA256.hexdigest(raw_token)
    update!(
      password_reset_token_digest: digest,
      password_reset_sent_at: Time.current
    )
    raw_token
  end

  def self.find_by_valid_reset_token(raw_token)
    return nil if raw_token.blank?

    digest = Digest::SHA256.hexdigest(raw_token)
    user = find_by(password_reset_token_digest: digest)
    return nil unless user&.password_reset_sent_at
    return nil if user.password_reset_sent_at < RESET_TOKEN_TTL.ago

    user
  end

  def clear_password_reset_token!
    update!(password_reset_token_digest: nil, password_reset_sent_at: nil)
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase.presence
  end
end
