puts "Seeding RentEase demo and baseline data..."

super_admin = User.find_or_create_by!(email: "superadmin@rentease.local") do |u|
  u.full_name = "RentEase Super Admin"
  u.phone = "+91-9000000001"
  u.password = "RentEase@123"
  u.role = "super_admin"
  u.status = "active"
end

property_admin = User.find_or_create_by!(email: "admin@rentease.local") do |u|
  u.full_name = "Aarav Sharma"
  u.phone = "+91-9000000002"
  u.password = "RentEase@123"
  u.role = "property_admin"
  u.status = "active"
end

prop1 = Property.find_or_create_by!(code: "GREEN-RES") do |p|
  p.name = "Green Residency"
  p.property_type = "apartment_complex"
  p.address_line_1 = "42 Park Avenue"
  p.city = "Bengaluru"
  p.state = "Karnataka"
  p.postal_code = "560001"
  p.created_by = super_admin
end

prop2 = Property.find_or_create_by!(code: "SUNRISE-APT") do |p|
  p.name = "Sunrise Apartments"
  p.property_type = "apartment_complex"
  p.address_line_1 = "18 Lake Road"
  p.city = "Pune"
  p.state = "Maharashtra"
  p.postal_code = "411001"
  p.created_by = super_admin
end

[ prop1, prop2 ].each do |prop|
  PropertyAdmin.find_or_create_by!(user: property_admin, property: prop, active: true) do |pa|
    pa.assigned_by = super_admin
    pa.assigned_at = Time.current
  end
end

TenantContext.with_property(prop1) do
  block_a = Building.find_or_create_by!(property: prop1, name: "Block A") { |b| b.code = "BLK-A"; b.floors_count = 5 }
  unit_101 = Unit.find_or_create_by!(property: prop1, building: block_a, unit_number: "101") { |u| u.unit_type = "flat"; u.floor = 1 }
  Unit.find_or_create_by!(property: prop1, building: block_a, unit_number: "102") { |u| u.unit_type = "flat"; u.floor = 1 }

  unless Occupancy.active.exists?(unit_id: unit_101.id)
    res = Occupancies::CreateService.call(
      actor: property_admin,
      property: prop1,
      unit: unit_101,
      move_in_date: Date.current - 30.days,
      resident_params: {
        email: "resident@rentease.local",
        full_name: "Priya Nair",
        phone: "+91-9888888881",
        password: "RentEase@123"
      }
    )
    occ = res[:occupancy]
    FamilyMember.find_or_create_by!(property: prop1, occupancy: occ, primary_resident: occ.primary_resident, full_name: "Rohan Nair") do |fm|
      fm.relationship = "Spouse"
    end
  end

  if DocumentRequirement.where(property: prop1).empty?
    Documents::CreateRequirementService.call(
      actor: property_admin,
      property: prop1,
      params: {
        name: "Aadhaar Card",
        description: "Government identity proof for primary resident",
        target_type: "primary_resident",
        required: true,
        review_required: true,
        deadline: Date.current + 14.days
      }
    )
    Documents::CreateRequirementService.call(
      actor: property_admin,
      property: prop1,
      params: {
        name: "Passport Photograph",
        description: "Recent photograph for every family member",
        target_type: "family_member",
        required: true,
        review_required: true,
        deadline: Date.current + 14.days
      }
    )
  end

  if Policy.where(property: prop1).empty?
    pol = Policy.create!(property: prop1, title: "Community & Visitor Guidelines", category: "visitor_rules", requires_acknowledgement: true, created_by: property_admin)
    PolicyVersion.create!(property: prop1, policy: pol, version_number: 1, title: pol.title, body: "Visitors must register at the main gate. Quiet hours are 10:00 PM to 6:00 AM.", effective_date: Date.current)
    Policies::PublishService.call(actor: property_admin, policy: pol)
  end

  PaymentMethod.find_or_create_by!(property: prop1, display_name: "Green Residency UPI") do |pm|
    pm.method_type = "upi"
    pm.upi_id = "greenresidency@upi"
    pm.account_name = "Green Residency Management"
    pm.instructions = "Pay via any UPI app and submit the 12-digit UTR reference."
  end

  occ = Occupancy.active.find_by(unit: unit_101)
  if occ && Billing.where(property: prop1).empty?
    BillingServices::CreateBillService.call(
      actor: property_admin,
      property: prop1,
      occupancy: occ,
      billing_period: Date.current.strftime("%Y-%m"),
      due_date: Date.current + 10.days,
      issue_now: true,
      items: [
        { description: "Monthly Occupancy Charge", category: "rent", quantity: 1, unit_amount_paise: 1_500_000 },
        { description: "Water & Maintenance", category: "maintenance", quantity: 1, unit_amount_paise: 150_000 }
      ]
    )
  end
end

[
  {
    slug: "what-is-occupancy",
    category: "Core Concepts",
    title: "What is an Occupancy in RentEase?",
    content: "RentEase tracks households via Occupancy records rather than traditional leases. Each occupancy links a Primary Resident household to a unit for a move-in period and preserves complete historical records when moving out or transferring units."
  },
  {
    slug: "manual-payments-how-it-works",
    category: "Billing & Payments",
    title: "How do manual payments work?",
    content: "Residents view their issued bill and the property's UPI or bank instructions, pay outside RentEase, and submit the transaction reference and optional screenshot. Bill balances only update after a Property Admin verifies the payment."
  },
  {
    slug: "family-member-accounts",
    category: "Households",
    title: "Do family members need separate logins?",
    content: "No. One Primary Resident login manages the household profile, family member records, document uploads, policy acknowledgements, and payment submissions."
  }
].each do |faq|
  CuratedKnowledgeEntry.find_or_create_by!(slug: faq[:slug]) do |entry|
    entry.category = faq[:category]
    entry.title = faq[:title]
    entry.content = faq[:content]
    entry.published = true
  end
end

puts "Seed complete! Logins: superadmin@rentease.local / admin@rentease.local / resident@rentease.local (Password: RentEase@123)"
