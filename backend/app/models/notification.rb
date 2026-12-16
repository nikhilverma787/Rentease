class Notification < ApplicationRecord
  belongs_to :property, optional: true
  belongs_to :user

  validates :event_type, presence: true
  validates :title, presence: true
  validates :body, presence: true

  scope :unread, -> { where(read_at: nil) }
  scope :recent, -> { order(created_at: :desc) }

  def mark_read!
    update!(read_at: Time.current) if read_at.nil?
  end
end
