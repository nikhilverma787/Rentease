class SendNotificationEmailJob < ApplicationJob
  queue_as :default
  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  def perform(notification_id)
    notification = Notification.includes(:user).find_by(id: notification_id)
    return if notification.nil? || notification.email_sent_at.present?
    return unless notification.user.active_for_authentication?

    NotificationMailer.generic_notification_email(notification).deliver_now
    notification.update!(email_sent_at: Time.current)
  end
end
