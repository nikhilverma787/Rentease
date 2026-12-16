module TenantContext
  THREAD_KEY_PROPERTY_ID = :rentease_current_property_id
  THREAD_KEY_RLS_BYPASS = :rentease_rls_bypass

  module_function

  def current_property
    ActsAsTenant.current_tenant
  end

  def with_property(property, &block)
    raise ArgumentError, "Property must be provided" if property.nil?

    prev_tenant = ActsAsTenant.current_tenant
    prev_prop_id = Thread.current[THREAD_KEY_PROPERTY_ID]
    prev_bypass = Thread.current[THREAD_KEY_RLS_BYPASS]

    ActiveRecord::Base.transaction do
      set_pg_config("app.rls_bypass", "false")
      set_pg_config("app.current_property_id", property.id.to_s)
      Thread.current[THREAD_KEY_PROPERTY_ID] = property.id.to_s
      Thread.current[THREAD_KEY_RLS_BYPASS] = "false"
      ActsAsTenant.with_tenant(property, &block)
    end
  ensure
    restore_pg_config(prev_prop_id, prev_bypass)
    ActsAsTenant.current_tenant = prev_tenant
  end

  def with_rls_bypass(actor: nil, reason: nil, request_id: nil, ip_address: nil, &block)
    prev_tenant = ActsAsTenant.current_tenant
    prev_prop_id = Thread.current[THREAD_KEY_PROPERTY_ID]
    prev_bypass = Thread.current[THREAD_KEY_RLS_BYPASS]

    ActiveRecord::Base.transaction do
      set_pg_config("app.current_property_id", "")
      set_pg_config("app.rls_bypass", "true")
      Thread.current[THREAD_KEY_PROPERTY_ID] = ""
      Thread.current[THREAD_KEY_RLS_BYPASS] = "true"
      ActsAsTenant.current_tenant = nil

      if actor&.super_admin? && reason.present?
        AuditLogger.log!(
          actor: actor,
          action: "privileged_cross_property_access",
          resource_type: "Platform",
          request_id: request_id,
          ip_address: ip_address,
          metadata: { reason: reason }
        )
      end

      block.call
    end
  ensure
    restore_pg_config(prev_prop_id, prev_bypass)
    ActsAsTenant.current_tenant = prev_tenant
  end

  def reset!
    Thread.current[THREAD_KEY_PROPERTY_ID] = nil
    Thread.current[THREAD_KEY_RLS_BYPASS] = nil
    ActsAsTenant.current_tenant = nil
    return unless ActiveRecord::Base.connection_pool.active_connection?

    conn = ActiveRecord::Base.connection
    return unless conn.transaction_open? || !conn.pool.nil?

    set_pg_config("app.current_property_id", "")
    set_pg_config("app.rls_bypass", "false")
  rescue ActiveRecord::ConnectionNotEstablished, PG::Error
    nil
  end

  def set_pg_config(key, value)
    conn = ActiveRecord::Base.connection
    conn.execute("SELECT set_config(#{conn.quote(key)}, #{conn.quote(value.to_s)}, true)")
  end
  private_class_method :set_pg_config

  def restore_pg_config(prev_prop_id, prev_bypass)
    Thread.current[THREAD_KEY_PROPERTY_ID] = prev_prop_id
    Thread.current[THREAD_KEY_RLS_BYPASS] = prev_bypass
    return unless ActiveRecord::Base.connection_pool.active_connection?

    conn = ActiveRecord::Base.connection
    return unless conn.transaction_open?

    set_pg_config("app.current_property_id", prev_prop_id.to_s)
    set_pg_config("app.rls_bypass", prev_bypass.presence || "false")
  rescue ActiveRecord::ConnectionNotEstablished, PG::Error
    nil
  end
  private_class_method :restore_pg_config
end
