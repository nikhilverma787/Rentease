export type UserRole = 'super_admin' | 'property_admin' | 'primary_resident'
export type UserStatus = 'pending_activation' | 'active' | 'suspended' | 'deactivated'

export interface User {
  id: number
  email: string
  full_name: string
  phone?: string | null
  role: UserRole
  status: UserStatus
  last_login_at?: string | null
  created_at: string
}

export interface PropertySummary {
  id: number
  name: string
  code: string
  property_type?: string
  status?: string
  occupancy_id?: number
  occupancy_status?: string
  unit_id?: number
  unit_number?: string
}

export interface Property extends PropertySummary {
  address_line_1?: string | null
  address_line_2?: string | null
  city?: string | null
  state?: string | null
  postal_code?: string | null
  country: string
  admins?: Array<{ id: number; full_name: string; email: string; status: string }>
  created_at: string
}

export interface Building {
  id: number
  property_id: number
  name: string
  code?: string | null
  floors_count?: number | null
  description?: string | null
  status: string
}

export interface Unit {
  id: number
  property_id: number
  building_id?: number | null
  building_name?: string | null
  unit_number: string
  unit_type: string
  floor?: number | null
  occupancy_status: string
  description?: string | null
  active_occupancy_id?: number | null
  primary_resident_name?: string | null
}

export interface Occupancy {
  id: number
  property_id: number
  property_name?: string
  unit_id: number
  unit_number: string
  unit_type: string
  building_name?: string | null
  primary_resident: {
    id: number
    full_name: string
    email: string
    phone?: string | null
    status: string
  }
  status: string
  move_in_date: string
  move_out_date?: string | null
  move_out_reason?: string | null
  transferred_from_occupancy_id?: number | null
  family_members_count: number
}

export interface FamilyMember {
  id: number
  property_id: number
  occupancy_id: number
  unit_number?: string
  full_name: string
  relationship: string
  date_of_birth?: string | null
  phone?: string | null
  email?: string | null
  gender?: string | null
  active: boolean
}

export interface DocumentRequirement {
  id: number
  property_id: number
  name: string
  description?: string | null
  target_type: 'primary_resident' | 'family_member' | 'household'
  required: boolean
  review_required: boolean
  deadline?: string | null
  renewal_interval_days?: number | null
  allowed_formats: string[]
  max_file_size_bytes: number
  applicable_unit_types: string[]
  applicable_unit_ids: number[]
  status: string
}

export interface DocumentSubmission {
  id: number
  document_request_id: number
  version_number: number
  status: string
  original_filename: string
  content_type: string
  byte_size: number
  notes?: string | null
  submitted_at: string
  download_path: string
  reviews: Array<{
    id: number
    decision: string
    reason?: string | null
    reviewed_at: string
  }>
}

export interface DocumentRequest {
  id: number
  property_id: number
  occupancy_id: number
  unit_number: string
  primary_resident_name: string
  requirement: {
    id: number
    name: string
    description?: string | null
    target_type: string
    required: boolean
    review_required: boolean
    allowed_formats: string[]
    max_file_size_bytes: number
  }
  target_type: string
  target_name: string
  status: string
  due_date?: string | null
  expires_at?: string | null
  waived_reason?: string | null
  submissions: DocumentSubmission[]
}

export interface PolicyItem {
  id: number
  property_id: number
  title: string
  category: string
  status: 'draft' | 'published' | 'archived'
  requires_acknowledgement: boolean
  current_version?: {
    id: number
    version_number: number
    title: string
    body: string
    effective_date: string
    published_at?: string | null
    acknowledged_at?: string | null
  } | null
  versions_count: number
  updated_at: string
}

export interface BillingItem {
  id: number
  description: string
  category: string
  quantity: number
  unit_amount_paise: number
  total_paise: number
}

export interface Billing {
  id: number
  property_id: number
  occupancy_id: number
  unit_number: string
  primary_resident_id: number
  primary_resident_name: string
  bill_number: string
  billing_period: string
  issue_date?: string | null
  due_date: string
  currency: string
  subtotal_paise: number
  discount_paise: number
  adjustment_paise: number
  total_paise: number
  paid_paise: number
  outstanding_paise: number
  status: string
  raw_status: string
  notes?: string | null
  void_reason?: string | null
  items: BillingItem[]
  adjustments: Array<{ id: number; amount_paise: number; reason: string; created_at: string }>
}

export interface PaymentMethod {
  id: number
  property_id: number
  method_type: string
  display_name: string
  upi_id?: string | null
  phone_number?: string | null
  account_name?: string | null
  instructions?: string | null
  active: boolean
  has_qr_code: boolean
  qr_code_path?: string | null
}

export interface PaymentRecord {
  id: number
  property_id: number
  occupancy_id: number
  unit_number: string
  billing_id: number
  bill_number: string
  bill_outstanding_paise: number
  payment_method_id?: number | null
  payment_method_name?: string | null
  submitted_by_id: number
  submitted_by_name: string
  amount_paise: number
  transaction_reference: string
  payment_date: string
  status: string
  resident_notes?: string | null
  rejection_reason?: string | null
  verified_at?: string | null
  rejected_at?: string | null
  has_evidence: boolean
  evidence_path?: string | null
  created_at: string
}

export interface NotificationItem {
  id: number
  property_id?: number | null
  event_type: string
  title: string
  body: string
  read_at?: string | null
  created_at: string
}

export interface AuditLogEntry {
  id: number
  actor_id?: number | null
  actor_role?: string | null
  property_id?: number | null
  action: string
  resource_type: string
  resource_id?: number | null
  metadata: Record<string, unknown>
  created_at: string
}
