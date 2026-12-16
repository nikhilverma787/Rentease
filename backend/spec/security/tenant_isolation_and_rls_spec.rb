require "rails_helper"

RSpec.describe "Tenant Isolation, PostgreSQL RLS, and API Security", type: :request do
  let!(:super_admin) do
    User.create!(email: "sa@test.local", full_name: "SA", password: "RentEase@123", role: "super_admin", status: "active")
  end
  let!(:admin_a) do
    User.create!(email: "admin_a@test.local", full_name: "Admin A", password: "RentEase@123", role: "property_admin", status: "active")
  end
  let!(:admin_b) do
    User.create!(email: "admin_b@test.local", full_name: "Admin B", password: "RentEase@123", role: "property_admin", status: "active")
  end
  let!(:prop_a) { Property.create!(name: "Alpha Heights", code: "ALPHA", property_type: "apartment_complex", created_by: super_admin) }
  let!(:prop_b) { Property.create!(name: "Beta Villas", code: "BETA", property_type: "independent_houses", created_by: super_admin) }

  before do
    PropertyAdmin.create!(user: admin_a, property: prop_a, assigned_by: super_admin, assigned_at: Time.current)
    PropertyAdmin.create!(user: admin_b, property: prop_b, assigned_by: super_admin, assigned_at: Time.current)
  end

  it "runs under the non-owner rentease_app role without BYPASSRLS" do
    role_info = ActiveRecord::Base.connection.select_one(
      "SELECT current_user, rolsuper, rolbypassrls FROM pg_roles WHERE rolname = current_user"
    )
    expect(role_info["current_user"]).to eq("rentease_app")
    expect(role_info["rolsuper"]).to be(false)
    expect(role_info["rolbypassrls"]).to be(false)
  end

  it "blocks reading tenant rows via PostgreSQL RLS when tenant context is unset and isolates properties across pooled reuse" do
    unit_a = TenantContext.with_property(prop_a) do
      Unit.create!(property: prop_a, unit_number: "A-101", unit_type: "flat")
    end
    unit_b = TenantContext.with_property(prop_b) do
      Unit.create!(property: prop_b, unit_number: "B-201", unit_type: "house")
    end

    # Outside any TenantContext, PG RLS returns 0 rows even with unscoped query
    expect(Unit.unscoped.count).to eq(0)

    # Inside prop_a context, only unit_a is visible
    TenantContext.with_property(prop_a) do
      expect(Unit.unscoped.pluck(:id)).to eq([ unit_a.id ])
    end

    # After TenantContext exits (simulating pooled connection reuse), no tenant state leaks
    expect(Unit.unscoped.count).to eq(0)

    # Inside prop_b context, only unit_b is visible
    TenantContext.with_property(prop_b) do
      expect(Unit.unscoped.pluck(:id)).to eq([ unit_b.id ])
    end
  end

  it "enforces append-only audit_logs at the PostgreSQL role level" do
    log = AuditLogger.log!(actor: super_admin, action: "test_event", resource_type: "Platform")
    expect {
      ActiveRecord::Base.transaction(requires_new: true) do
        ActiveRecord::Base.connection.execute("UPDATE audit_logs SET action = 'tampered' WHERE id = #{log.id}")
      end
    }.to raise_error(ActiveRecord::StatementInvalid, /permission denied/i)

    expect {
      ActiveRecord::Base.transaction(requires_new: true) do
        ActiveRecord::Base.connection.execute("DELETE FROM audit_logs WHERE id = #{log.id}")
      end
    }.to raise_error(ActiveRecord::StatementInvalid, /permission denied/i)
  end

  it "blocks cross-property API requests with forged X-Property-Id headers" do
    TenantContext.with_property(prop_b) do
      Unit.create!(property: prop_b, unit_number: "B-101", unit_type: "house")
    end

    login_as(admin_a)
    get "/api/v1/units", headers: auth_headers("X-Property-Id" => prop_b.id.to_s)
    expect(response).to have_http_status(:forbidden)
  end

  it "enforces CSRF token validation on authenticated mutating requests and rotates session on login" do
    login_as(admin_a)
    first_cookie = response.cookies["_rentease_session"]

    # Missing CSRF token is blocked
    post "/api/v1/units", params: { unit: { unit_number: "A-999", unit_type: "flat" } }, as: :json
    expect(response).to have_http_status(:forbidden)

    # Valid CSRF token succeeds
    post "/api/v1/units", params: { unit: { unit_number: "A-999", unit_type: "flat" } }, headers: auth_headers, as: :json
    expect(response).to have_http_status(:created)

    # Re-login rotates session cookie
    login_as(admin_a)
    second_cookie = response.cookies["_rentease_session"]
    expect(second_cookie).to be_present
    expect(second_cookie).not_to eq(first_cookie)
  end
end
