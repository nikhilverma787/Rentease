require "rails_helper"

RSpec.describe "Authentication and Super Admin Workflows", type: :request do
  let!(:super_admin) do
    User.create!(email: "super@test.local", full_name: "Super", password: "RentEase@123", role: "super_admin", status: "active")
  end

  it "allows Super Admin to create a property, create and invite a Property Admin, and activate account" do
    login_as(super_admin)

    post "/api/v1/admin/properties",
      params: { property: { name: "Oak Park", code: "OAK-PK", property_type: "apartment_complex", city: "Mumbai" } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    prop_id = response.parsed_body.dig("data", "id")

    post "/api/v1/admin/property-admins",
      params: { property_admin: { full_name: "Neha Verma", email: "neha@test.local", property_ids: [ prop_id ] } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    invite_token = response.parsed_body.dig("data", "invitation_token")
    expect(invite_token).to be_present

    delete "/api/v1/auth/logout", headers: auth_headers
    expect(response).to have_http_status(:ok)

    post "/api/v1/invitations/accept",
      params: { token: invite_token, password: "NewPassword@123" },
      as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("data", "user", "status")).to eq("active")

    # Suspended user cannot log in
    User.find_by!(email: "neha@test.local").update!(status: "suspended")
    post "/api/v1/auth/login", params: { email: "neha@test.local", password: "NewPassword@123" }, as: :json
    expect(response).to have_http_status(:forbidden)
  end

  it "supports password forgot and reset flow" do
    user = User.create!(email: "reset@test.local", full_name: "Reset User", password: "OldPassword@123", role: "primary_resident", status: "active")
    post "/api/v1/auth/password/forgot", params: { email: user.email }, as: :json
    expect(response).to have_http_status(:ok)

    raw_token = user.generate_password_reset_token!
    post "/api/v1/auth/password/reset", params: { token: raw_token, password: "UpdatedPass@123" }, as: :json
    expect(response).to have_http_status(:ok)

    post "/api/v1/auth/login", params: { email: user.email, password: "UpdatedPass@123" }, as: :json
    expect(response).to have_http_status(:ok)
  end

  it "prevents suspending super_admin accounts and blocks property_admins from mutating property code or status" do
    login_as(super_admin)

    patch "/api/v1/admin/users/#{super_admin.id}",
      params: { user: { status: "suspended" } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:unprocessable_entity)
    expect(super_admin.reload.status).to eq("active")

    put "/api/v1/admin/settings",
      params: { key: "empty_obj", value: {} },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:ok)

    prop = Property.create!(name: "Maple Court", code: "MAPLE", property_type: "apartment_complex", created_by: super_admin)
    pa = User.create!(email: "pa_guard@test.local", full_name: "PA Guard", password: "RentEase@123", role: "property_admin", status: "active")
    PropertyAdmin.create!(user: pa, property: prop, assigned_by: super_admin, assigned_at: Time.current)

    login_as(pa)
    patch "/api/v1/properties/#{prop.id}",
      params: { property: { name: "Maple Court Updated", code: "HACKED", status: "archived" } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:ok)
    prop.reload
    expect(prop.name).to eq("Maple Court Updated")
    expect(prop.code).to eq("MAPLE")
    expect(prop.status).to eq("active")
  end
end
