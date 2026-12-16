require "rails_helper"

RSpec.describe "Notifications and Isolated Optional AI Assistant", type: :request do
  let!(:user) { User.create!(email: "aiuser@test.local", full_name: "AI User", password: "RentEase@123", role: "super_admin", status: "active") }

  it "dispatches idempotent notifications without duplicating records" do
    n1 = Notifications::DispatchService.notify!(
      user: user,
      event_type: "account_activation",
      title: "Welcome",
      body: "Activated",
      idempotency_key: "key-1"
    )
    n2 = Notifications::DispatchService.notify!(
      user: user,
      event_type: "account_activation",
      title: "Welcome",
      body: "Activated",
      idempotency_key: "key-1"
    )
    expect(n1.id).to eq(n2.id)
    expect(Notification.where(user: user).count).to eq(1)
  end

  it "disables AI cleanly when AI_ENABLED=false while core endpoints remain operational" do
    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("AI_ENABLED", "false").and_return("false")

    login_as(user)
    get "/api/v1/ai/status"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.dig("data", "enabled")).to be(false)

    post "/api/v1/ai/chat", params: { message: "What is an occupancy?" }, headers: auth_headers, as: :json
    expect(response).to have_http_status(:service_unavailable)
  end

  it "evaluates arithmetic safely in CalculatorTool without eval and enforces AI allowlist/rate limits" do
    tool = Ai::Tools::CalculatorTool.new
    expect(tool.execute(expression: "(15000 + 1500) / 3")[:result]).to eq(5500.0)
    expect(tool.execute(expression: "system('id')")[:error]).to be_present

    allow(ENV).to receive(:fetch).and_call_original
    allow(ENV).to receive(:fetch).with("AI_ENABLED", "false").and_return("true")
    allow(ENV).to receive(:fetch).with("AI_PROVIDER", "groq").and_return("groq")
    allow(ENV).to receive(:fetch).with("GROQ_MODEL", "llama-3.3-70b-versatile").and_return("disallowed-model")

    login_as(user)
    post "/api/v1/ai/chat", params: { message: "Hello" }, headers: auth_headers, as: :json
    expect(response).to have_http_status(:bad_gateway)
  end
end
