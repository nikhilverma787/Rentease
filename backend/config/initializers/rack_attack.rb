# Be sure to restart your server when you modify this file.

class Rack::Attack
  Rack::Attack.cache.store = ActiveSupport::Cache::MemoryStore.new

  # Allow localhost health checks
  safelist("allow health check") do |req|
    req.path == "/up" || req.path == "/api/v1/health"
  end

  # Throttle login attempts by IP
  throttle("auth/login/ip", limit: ENV.fetch("RATE_LIMIT_LOGIN_PER_MIN", Rails.env.production? ? 20 : 120).to_i, period: 1.minute) do |req|
    req.ip if req.path == "/api/v1/auth/login" && req.post?
  end

  # Throttle password reset requests
  throttle("auth/password/ip", limit: 10, period: 15.minutes) do |req|
    req.ip if req.path.start_with?("/api/v1/auth/password") && req.post?
  end

  # Throttle AI assistant requests per IP
  throttle("ai/ip", limit: 30, period: 1.minute) do |req|
    req.ip if req.path.start_with?("/api/v1/ai") && req.post?
  end

  # General API throttle
  throttle("api/ip", limit: 300, period: 1.minute) do |req|
    req.ip if req.path.start_with?("/api/")
  end

  self.throttled_responder = lambda do |request|
    match_data = request.env["rack.attack.match_data"] || {}
    retry_after = (match_data[:period] || 60).to_i
    [
      429,
      {
        "Content-Type" => "application/json",
        "Retry-After" => retry_after.to_s
      },
      [ {
        error: {
          code: "rate_limited",
          message: "Too many requests. Please try again later.",
          retry_after: retry_after
        }
      }.to_json ]
    ]
  end
end
