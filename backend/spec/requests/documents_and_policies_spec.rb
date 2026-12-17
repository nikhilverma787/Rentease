require "rails_helper"

RSpec.describe "Dynamic Documents and Versioned Policies", type: :request do
  let!(:super_admin) { User.create!(email: "sa3@test.local", full_name: "SA", password: "RentEase@123", role: "super_admin", status: "active") }
  let!(:admin) { User.create!(email: "pa3@test.local", full_name: "PA", password: "RentEase@123", role: "property_admin", status: "active") }
  let!(:property) { Property.create!(name: "Cedar Oaks", code: "CEDAR", property_type: "apartment_complex", created_by: super_admin) }
  let!(:unit) { TenantContext.with_property(property) { Unit.create!(property: property, unit_number: "C-10", unit_type: "flat") } }
  let!(:other_resident) { User.create!(email: "outsider@test.local", full_name: "Outsider", password: "RentEase@123", role: "primary_resident", status: "active") }

  before do
    PropertyAdmin.create!(user: admin, property: property, assigned_by: super_admin, assigned_at: Time.current)
    res = Occupancies::CreateService.call(
      actor: admin,
      property: property,
      unit: unit,
      move_in_date: Date.current,
      resident_params: { full_name: "Ananya Rao", email: "ananya@test.local", password: "RentEase@123" }
    )
    @occ = res[:occupancy]
    @resident = @occ.primary_resident
    TenantContext.with_property(property) do
      FamilyMember.create!(property: property, occupancy: @occ, primary_resident: @resident, full_name: "Vikram Rao", relationship: "Spouse")
    end
  end

  it "generates per-target requests, validates uploads, preserves submission history, and blocks unauthorized downloads" do
    login_as(admin)

    # Requirement targeting every family member
    post "/api/v1/document-requirements",
      params: {
        document_requirement: {
          name: "ID Proof",
          target_type: "family_member",
          required: true,
          review_required: true,
          allowed_formats: [ "pdf" ]
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)

    # Resident sees 1 request for Vikram Rao
    login_as(@resident)
    get "/api/v1/document-requests"
    expect(response).to have_http_status(:ok)
    req_id = response.parsed_body.dig("data", 0, "id")
    expect(response.parsed_body.dig("data", 0, "target_name")).to eq("Vikram Rao")

    # Executable file is rejected by signature validation
    post "/api/v1/document-requests/#{req_id}/submit",
      params: { file: sample_exe_upload },
      headers: auth_headers
    expect(response).to have_http_status(:unprocessable_entity)

    # Valid PDF upload v1
    post "/api/v1/document-requests/#{req_id}/submit",
      params: { file: sample_pdf_upload(filename: "vikram_v1.pdf") },
      headers: auth_headers
    expect(response).to have_http_status(:created)
    sub1_id = response.parsed_body.dig("data", "id")

    # Unauthorized resident cannot download submission
    login_as(other_resident)
    get "/api/v1/document-submissions/#{sub1_id}/download"
    expect(response).to have_http_status(:forbidden)

    # Admin requests resubmission with reason
    login_as(admin)
    post "/api/v1/document-submissions/#{sub1_id}/request-resubmission",
      params: { reason: "Scan is blurry" },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("data", "status")).to eq("resubmission_required")

    # Resident uploads v2; v1 history remains intact
    login_as(@resident)
    post "/api/v1/document-requests/#{req_id}/submit",
      params: { file: sample_pdf_upload(filename: "vikram_v2.pdf") },
      headers: auth_headers
    expect(response).to have_http_status(:created)
    expect(response.parsed_body.dig("data", "version_number")).to eq(2)

    get "/api/v1/document-requests/#{req_id}"
    expect(response.parsed_body.dig("data", "submissions").size).to eq(2)
  end

  it "publishes versioned policies and records resident acknowledgements" do
    login_as(admin)
    post "/api/v1/policies",
      params: { policy: { title: "Parking Rules", category: "parking_rules", body: "One slot per flat.", effective_date: Date.current.to_s } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    policy_id = response.parsed_body.dig("data", "id")

    post "/api/v1/policies/#{policy_id}/publish", headers: auth_headers, as: :json
    expect(response).to have_http_status(:ok)

    login_as(@resident)
    post "/api/v1/policies/#{policy_id}/acknowledgements", headers: auth_headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("data", "acknowledged_at")).to be_present

    # Updating a published policy and republishing promotes v2 cleanly without skipping a version
    login_as(admin)
    patch "/api/v1/policies/#{policy_id}",
      params: { policy: { body: "Two slots per flat." } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:ok)

    post "/api/v1/policies/#{policy_id}/publish", headers: auth_headers, as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("data", "current_version", "version_number")).to eq(2)
  end
end
