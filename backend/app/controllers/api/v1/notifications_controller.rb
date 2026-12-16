module Api
  module V1
    class NotificationsController < ApplicationController
      def index
        notifications = policy_scope(Notification).recent.limit(params.fetch(:limit, 50).to_i.clamp(1, 200))
        unread_count = policy_scope(Notification).unread.count
        render_success(
          {
            unread_count: unread_count,
            items: notifications.map { |n| serialize_notification(n) }
          }
        )
      end

      def mark_read
        notification = policy_scope(Notification).find(params[:id])
        authorize notification, :mark_read?
        notification.mark_read!
        render_success(serialize_notification(notification))
      end

      def mark_all_read
        policy_scope(Notification).unread.update_all(read_at: Time.current)
        render_success({ marked_all_read: true })
      end

      def preferences
        prefs = current_user.notification_preferences.order(:event_type)
        render_success(prefs.map { |p| { id: p.id, event_type: p.event_type, in_app_enabled: p.in_app_enabled, email_enabled: p.email_enabled } })
      end

      def update_preference
        event_type = params.require(:event_type)
        pref = current_user.notification_preferences.find_or_initialize_by(event_type: event_type)
        pref.in_app_enabled = ActiveModel::Type::Boolean.new.cast(params[:in_app_enabled]) if params.key?(:in_app_enabled)
        pref.email_enabled = ActiveModel::Type::Boolean.new.cast(params[:email_enabled]) if params.key?(:email_enabled)
        pref.save!
        render_success({ id: pref.id, event_type: pref.event_type, in_app_enabled: pref.in_app_enabled, email_enabled: pref.email_enabled })
      end

      private

      def serialize_notification(n)
        {
          id: n.id,
          property_id: n.property_id,
          event_type: n.event_type,
          title: n.title,
          body: n.body,
          read_at: n.read_at&.iso8601,
          created_at: n.created_at.iso8601
        }
      end
    end
  end
end
