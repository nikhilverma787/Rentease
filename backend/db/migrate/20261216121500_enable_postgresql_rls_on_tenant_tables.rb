class EnablePostgresqlRlsOnTenantTables < ActiveRecord::Migration[8.1]
  TENANT_TABLES = %w[
    buildings
    units
    occupancies
    family_members
    document_requirements
    document_requests
    document_submissions
    document_reviews
    policies
    policy_versions
    policy_acknowledgements
    billings
    billing_items
    billing_adjustments
    payment_methods
    payments
    payment_allocations
  ].freeze

  def up
    TENANT_TABLES.each do |table|
      execute "ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY;"
      execute "ALTER TABLE #{table} FORCE ROW LEVEL SECURITY;"
      execute <<~SQL
        CREATE POLICY tenant_isolation_policy ON #{table}
          USING (
            current_setting('app.rls_bypass', true) = 'true'
            OR (
              NULLIF(current_setting('app.current_property_id', true), '')::bigint IS NOT NULL
              AND property_id = NULLIF(current_setting('app.current_property_id', true), '')::bigint
            )
          )
          WITH CHECK (
            current_setting('app.rls_bypass', true) = 'true'
            OR (
              NULLIF(current_setting('app.current_property_id', true), '')::bigint IS NOT NULL
              AND property_id = NULLIF(current_setting('app.current_property_id', true), '')::bigint
            )
          );
      SQL
    end

    app_role = ENV.fetch("RENTEASE_APP_DB_USER", "rentease_app")
    execute "REVOKE UPDATE, DELETE ON audit_logs FROM #{quote_column_name(app_role)};"
  end

  def down
    app_role = ENV.fetch("RENTEASE_APP_DB_USER", "rentease_app")
    execute "GRANT UPDATE, DELETE ON audit_logs TO #{quote_column_name(app_role)};"

    TENANT_TABLES.reverse_each do |table|
      execute "DROP POLICY IF EXISTS tenant_isolation_policy ON #{table};"
      execute "ALTER TABLE #{table} NO FORCE ROW LEVEL SECURITY;"
      execute "ALTER TABLE #{table} DISABLE ROW LEVEL SECURITY;"
    end
  end
end
