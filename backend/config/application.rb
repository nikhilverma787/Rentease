require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
require "action_mailbox/engine"
require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"

Bundler.require(*Rails.groups)

module Backend
  class Application < Rails::Application
    config.load_defaults 8.1

    config.autoload_lib(ignore: %w[assets tasks])
    config.api_only = true

    # Enable HTTP-only cookie sessions and CSRF protection for SPA <-> API auth
    config.middleware.use ActionDispatch::Cookies
    config.middleware.use ActionDispatch::Session::CookieStore,
      key: "_rentease_session",
      httponly: true,
      same_site: :lax,
      secure: Rails.env.production? || ENV["SESSION_COOKIE_SECURE"] == "true"

    # Rate limiting middleware
    config.middleware.use Rack::Attack

    # Solid Queue for background jobs
    config.active_job.queue_adapter = :solid_queue

    # Preserve PostgreSQL RLS policies, CHECK constraints, and partial indexes
    config.active_record.schema_format = :sql

    # Request ID tagging in logs
    config.log_tags = [ :request_id ]
  end
end
