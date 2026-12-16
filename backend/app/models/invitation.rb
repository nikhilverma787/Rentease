class Invitation < ApplicationRecord
  DEFAULT_TTL = 72.hours

  belongs_to :user
  belongs_to :invited_by, class_name: "User", optional: true
  belongs_to :property, optional: true

  validates :token_digest, presence: true, uniqueness: true
  validates :expires_at, presence: true

  scope :pending, -> { where(accepted_at: nil, revoked_at: nil).where("expires_at > ?", Time.current) }

  def self.issue_for!(user:, invited_by:, property: nil, ttl: DEFAULT_TTL)
    raw_token = SecureRandom.urlsafe_base64(32)
    invitation = create!(
      user: user,
      invited_by: invited_by,
      property: property,
      token_digest: Digest::SHA256.hexdigest(raw_token),
      expires_at: Time.current + ttl
    )
    [ invitation, raw_token ]
  end

  def self.find_valid_by_token(raw_token)
    return nil if raw_token.blank?

    pending.find_by(token_digest: Digest::SHA256.hexdigest(raw_token))
  end

  def accept!(password:, full_name: nil)
    transaction do
      user_attrs = { password: password, status: "active" }
      user_attrs[:full_name] = full_name if full_name.present?
      user.update!(user_attrs)
      update!(accepted_at: Time.current)
    end
  end
end
