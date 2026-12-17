require "rails_helper"

RSpec.describe "Billing and Manual Payment Verification", type: :request do
  let!(:super_admin) { User.create!(email: "sa4@test.local", full_name: "SA", password: "RentEase@123", role: "super_admin", status: "active") }
  let!(:admin) { User.create!(email: "pa4@test.local", full_name: "PA", password: "RentEase@123", role: "property_admin", status: "active") }
  let!(:property) { Property.create!(name: "Palm Grove", code: "PALM", property_type: "apartment_complex", created_by: super_admin) }
  let!(:unit) { TenantContext.with_property(property) { Unit.create!(property: property, unit_number: "P-1", unit_type: "flat") } }

  before do
    PropertyAdmin.create!(user: admin, property: property, assigned_by: super_admin, assigned_at: Time.current)
    res = Occupancies::CreateService.call(
      actor: admin,
      property: property,
      unit: unit,
      move_in_date: Date.current,
      resident_params: { full_name: "Dev Patel", email: "dev@test.local", password: "RentEase@123" }
    )
    @occ = res[:occupancy]
    @resident = @occ.primary_resident
    @pm = TenantContext.with_property(property) do
      PaymentMethod.create!(property: property, method_type: "upi", display_name: "Palm UPI", upi_id: "palm@upi")
    end
  end

  it "calculates totals in paise server-side, supports partial payments, and prevents duplicate verification" do
    login_as(admin)

    post "/api/v1/billings",
      params: {
        billing: {
          occupancy_id: @occ.id,
          billing_period: "2026-12",
          due_date: (Date.current + 7.days).to_s,
          discount_paise: 50_000,
          issue_now: true,
          items: [
            { description: "Monthly Rent", category: "rent", quantity: 1, unit_amount_paise: 1_000_000 },
            { description: "Water", category: "water", quantity: 2, unit_amount_paise: 25_000 }
          ]
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    bill_id = response.parsed_body.dig("data", "id")
    expect(response.parsed_body.dig("data", "subtotal_paise")).to eq(1_050_000)
    expect(response.parsed_body.dig("data", "total_paise")).to eq(1_000_000)
    expect(response.parsed_body.dig("data", "outstanding_paise")).to eq(1_000_000)

    # Resident submits partial payment of Rs 4,000 (400,000 paise)
    login_as(@resident)
    post "/api/v1/payments",
      params: {
        payment: {
          billing_id: bill_id,
          payment_method_id: @pm.id,
          amount_paise: 400_000,
          transaction_reference: "UTR123456",
          payment_date: Date.current.to_s
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    pay1_id = response.parsed_body.dig("data", "id")

    # Submitting does NOT reduce bill balance until verified
    get "/api/v1/billings/#{bill_id}"
    expect(response.parsed_body.dig("data", "outstanding_paise")).to eq(1_000_000)

    # Admin verifies first partial payment
    login_as(admin)
    post "/api/v1/payments/#{pay1_id}/verify", headers: auth_headers, as: :json
    expect(response).to have_http_status(:ok)

    # Duplicate verification is rejected
    post "/api/v1/payments/#{pay1_id}/verify", headers: auth_headers, as: :json
    expect(response).to have_http_status(:unprocessable_entity)

    get "/api/v1/billings/#{bill_id}"
    expect(response.parsed_body.dig("data", "paid_paise")).to eq(400_000)
    expect(response.parsed_body.dig("data", "outstanding_paise")).to eq(600_000)
    expect(response.parsed_body.dig("data", "status")).to eq("partially_paid")

    # Resident submits remaining Rs 6,000 and admin verifies -> bill becomes paid
    login_as(@resident)
    post "/api/v1/payments",
      params: {
        payment: {
          billing_id: bill_id,
          payment_method_id: @pm.id,
          amount_paise: 600_000,
          transaction_reference: "UTR789012",
          payment_date: Date.current.to_s
        }
      },
      headers: auth_headers,
      as: :json
    pay2_id = response.parsed_body.dig("data", "id")

    login_as(admin)
    post "/api/v1/payments/#{pay2_id}/verify", headers: auth_headers, as: :json
    expect(response).to have_http_status(:ok)

    get "/api/v1/billings/#{bill_id}"
    expect(response.parsed_body.dig("data", "outstanding_paise")).to eq(0)
    expect(response.parsed_body.dig("data", "status")).to eq("paid")
  end

  it "returns 422 on invalid dates and rejects adjustments that reduce total below zero" do
    login_as(admin)

    post "/api/v1/billings",
      params: {
        billing: {
          occupancy_id: @occ.id,
          billing_period: "2026-12",
          due_date: "not-a-date",
          items: [ { description: "Rent", category: "rent", quantity: 1, unit_amount_paise: 100_000 } ]
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body.dig("error", "code")).to eq("invalid_date")

    post "/api/v1/billings",
      params: {
        billing: {
          occupancy_id: @occ.id,
          billing_period: "2026-12",
          due_date: (Date.current + 5.days).to_s,
          issue_now: true,
          items: [ { description: "Rent", category: "rent", quantity: 1, unit_amount_paise: 100_000 } ]
        }
      },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:created)
    bill_id = response.parsed_body.dig("data", "id")

    post "/api/v1/billings/#{bill_id}/adjust",
      params: { adjustment: { amount_paise: -150_000, reason: "Too large" } },
      headers: auth_headers,
      as: :json
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.parsed_body.dig("error", "code")).to eq("invalid_adjustment")
  end
end
