module Api
  module V1
    module Admin
      class BaseController < ApplicationController
        before_action :require_super_admin!

        private

        def require_super_admin!
          return if current_user&.super_admin?

          render_error(code: "forbidden", message: "Super Admin access required.", status: :forbidden)
        end
      end
    end
  end
end
