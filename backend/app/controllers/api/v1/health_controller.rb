module Api
  module V1
    class HealthController < ApplicationController
      skip_before_action :authenticate_user!, raise: false

      def show
        db_ok = ActiveRecord::Base.connection.select_value("SELECT 1") == 1
        render_success(
          {
            status: db_ok ? "ok" : "degraded",
            service: "rentease-api",
            timestamp: Time.current.iso8601
          }
        )
      end
    end
  end
end
