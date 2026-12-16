module Notifications
  class DispatchService
    EVENT_TYPES = %w[
      resident_invitation account_activation new_document_requirement document_deadline_reminder
      document_approved document_rejected resubmission_requested new_policy_published
      policy_acknowledgement_reminder bill_issued bill_due_reminder payment_submitted
      payment_verified payment_rejected occupancy_transfer occupancy_closure
    ].freeze

    def self.notify!(user:, event_type:, title:, body:, property: nil, metadata: {}, idempotency_key: nil)
      return nil if user.blank?

      if idempotency_key.present?
        existing = Notification.find_by(idempotency_key: idempotency_key)
        return existing if existing
      end

      pref = NotificationPreference.find_by(user_id: user.id, event_type: event_type)
      in_app = pref ? pref.in_app_enabled : true
      send_email = pref ? pref.email_enabled : true

      return nil unless in_app || send_email

      notification = Notification.create!(
        user: user,
        property: property,
        event_type: event_type,
        title: title,
        body: body,
        metadata: metadata,
        idempotency_key: idempotency_key
      )

      if send_email
        ActiveRecord.after_all_transactions_commit do
          SendNotificationEmailJob.perform_later(notification.id)
        end
      end

      notification
    rescue ActiveRecord::RecordNotUnique
      Notification.find_by(idempotency_key: idempotency_key)
    end
  end
end
