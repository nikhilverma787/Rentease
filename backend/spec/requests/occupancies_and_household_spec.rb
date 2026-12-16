require "rails_helper"

RSpec.describe "Occupancies, Households, Move-Out and Unit Transfer", type: :request do
  let!(:super_admin) { User.create!(email: "sa2@test.local", full_name: "SA", password: "RentEase@123", role: "super_admin", status: "active") }
  let!(:admin) { User.create!(email: "pa2@test.local", full_name: "PA", password: "RentEase@123", role: "property_admin", status: "active") }
  let!(:property) { Property.create!(name: "Lotus Court", code: "LOTUS", property_type: "apartment_complex", created_by: super_admin) }
  let!(:unit1) { TenantContext.with_property(property) { Unit.create!(property: property, unit_number: "101", unit_type: "flat") } }
  let!(:unit2) { TenantContext.with_property(property) { Unit.create!(property: property, unit_number: "102", unit_type: "flat") } }

  before do
    PropertyAdmin.create!(user: admin, property: property, assigned_by: super_admin, assigned_at: Time.current)
  end

  it "manages occupancy creation, family members, unit transfer, and move-out while preserving history" do
    login_as(admin)

    # Assign household to unit 101
    post "/api/v1/units/#{unit1.id}/occupancies",
      params: {
        occupancy: {
          move_in_date: "2026-11-01",
          resident: { full_name: "Karan Mehta", email: "karan@test.local", phone: "9999999999", password: "RentEase@123" }
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    occ1_id = response.parsed_body.dig("data", "id")

    # Cannot assign a second active occupancy to unit1
    post "/api/v1/units/#{unit1.id}/occupancies",
      params: {
        occupancy: {
          move_in_date: "2026-11-05",
          resident: { full_name: "Other", email: "other@test.local", password: "RentEase@123" }
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:unprocessable_entity)

    # Issue a bill on occ1 before transfer
    post "/api/v1/billings",
      params: {
        billing: {
          occupancy_id: occ1_id,
          billing_period: "2026-11",
          due_date: "2026-11-15",
          issue_now: true,
          items: [ { description: "Rent", category: "rent", quantity: 1, unit_amount_paise: 1_000_000 } ]
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)

    # Resident logs in and adds a family member
    resident = User.find_by!(email: "karan@test.local")
    login_as(resident)
    post "/api/v1/household/family-members",
      params: { family_member: { full_name: "Meera Mehta", relationship: "Spouse" } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)

    # Admin transfers household from unit1 to unit2
    login_as(admin)
    post "/api/v1/occupancies/#{occ1_id}/transfer",
      params: { transfer: { destination_unit_id: unit2.id, transfer_date: "2026-12-01", reason: "Upgrading unit" } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    occ2_id = response.parsed_body.dig("data", "id")
    expect(response.parsed_body.dig("data", "transferred_from_occupancy_id")).to eq(occ1_id)
    expect(response.parsed_body.dig("data", "family_members_count")).to eq(1)

    # Verify unit1 is available and occ1 is closed, and old bill stayed on occ1 (not copied to occ2)
    TenantContext.with_property(property) do
      expect(unit1.reload.occupancy_status).to eq("available")
      expect(unit2.reload.occupancy_status).to eq("occupied")
      expect(Occupancy.find(occ1_id).status).to eq("closed")
      expect(Billing.where(occupancy_id: occ1_id).count).to eq(1)
      expect(Billing.where(occupancy_id: occ2_id).count).to eq(0)
    end

    # Close occ2 (move-out)
    post "/api/v1/occupancies/#{occ2_id}/close",
      params: { occupancy: { move_out_date: "2026-12-15", reason: "Relocating" } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("data", "status")).to eq("closed")
  end
end
