class NotificationMailer < ApplicationMailer
  default from: ENV.fetch("MAILER_FROM", "noreply@rentease.local")

  def invitation_email(user, raw_token, property: nil)
    @user = user
    @property = property
    @accept_url = "#{ENV.fetch('APP_BASE_URL', 'http://localhost:5173')}/accept-invitation?token=#{CGI.escape(raw_token)}"
    mail(to: user.email, subject: "Activate your RentEase account")
  end

  def password_reset_email(user, raw_token)
    @user = user
    @reset_url = "#{ENV.fetch('APP_BASE_URL', 'http://localhost:5173')}/reset-password?token=#{CGI.escape(raw_token)}"
    mail(to: user.email, subject: "Reset your RentEase password")
  end

  def generic_notification_email(notification)
    @notification = notification
    @user = notification.user
    mail(to: @user.email, subject: "[RentEase] #{@notification.title}")
  end
end
