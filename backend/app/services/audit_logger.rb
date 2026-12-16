module AuditLogger
  SENSITIVE_KEYS = %w[password password_confirmation token token_digest secret api_key].freeze

  module_function

  def log!(actor:, action:, resource_type:, resource_id: nil, property_id: nil, request_id: nil, ip_address: nil, metadata: {})
    sanitized = sanitize_metadata(metadata)
    AuditLog.create!(
      actor: actor,
      actor_role: actor&.role,
      property_id: property_id,
      action: action.to_s,
      resource_type: resource_type.to_s,
      resource_id: resource_id,
      request_id: request_id,
      ip_address: ip_address,
      metadata: sanitized,
      created_at: Time.current
    )
  end

  def sanitize_metadata(value)
    case value
    when Hash
      value.each_with_object({}) do |(k, v), acc|
        if SENSITIVE_KEYS.any? { |sk| k.to_s.downcase.include?(sk) }
          acc[k.to_s] = "[FILTERED]"
        else
          acc[k.to_s] = sanitize_metadata(v)
        end
      end
    when Array
      value.map { |item| sanitize_metadata(item) }
    else
      value
    end
  end
end
