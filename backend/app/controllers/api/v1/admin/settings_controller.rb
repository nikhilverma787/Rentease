module Api
  module V1
    module Admin
      class SettingsController < BaseController
        def index
          settings = PlatformSetting.order(:key).map do |s|
            { id: s.id, key: s.key, value: s.value, updated_at: s.updated_at.iso8601 }
          end
          render_success(settings)
        end

        def upsert
          key = params.require(:key).to_s.strip
          raise ActionController::ParameterMissing, :value unless params.key?(:value)

          raw_value = params[:value]
          value = raw_value.is_a?(ActionController::Parameters) ? raw_value.to_unsafe_h : raw_value
          setting = PlatformSetting.find_or_initialize_by(key: key)
          setting.value = value
          setting.updated_by = current_user
          setting.save!

          AuditLogger.log!(
            actor: current_user,
            action: "platform_setting_updated",
            resource_type: "PlatformSetting",
            resource_id: setting.id,
            request_id: request.request_id,
            ip_address: request.remote_ip,
            metadata: { key: key }
          )

          render_success({ id: setting.id, key: setting.key, value: setting.value, updated_at: setting.updated_at.iso8601 })
        end
      end
    end
  end
end
