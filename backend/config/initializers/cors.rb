Rails.application.config.middleware.insert_before 0, Rack::Cors do
  allow do
    origins ENV.fetch("FRONTEND_ORIGIN", "http://localhost:5173").split(",").map(&:strip)

    resource "*",
      headers: :any,
      expose: [ "X-Request-Id", "X-CSRF-Token" ],
      methods: %i[ get post put patch delete options head ],
      credentials: true
  end
end
