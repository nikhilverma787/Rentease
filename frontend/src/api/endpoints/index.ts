import { apiRequest } from '../client'
import type {
  AuditLogEntry,
  Billing,
  Building,
  DocumentRequest,
  DocumentRequirement,
  FamilyMember,
  NotificationItem,
  Occupancy,
  PaymentMethod,
  PaymentRecord,
  PolicyItem,
  Property,
  Unit,
  User,
} from '../types'

export function formatPaise(paise: number): string {
  const rupees = (paise || 0) / 100
  return new Intl.NumberFormat('en-IN', {
    style: 'currency',
    currency: 'INR',
    minimumFractionDigits: 2,
  }).format(rupees)
}

export const adminApi = {
  getDashboard: () =>
    apiRequest<{
      total_properties: number
      active_properties: number
      total_property_admins: number
      total_resident_accounts: number
      suspended_accounts: number
      total_units: number
      active_occupancies: number
      recent_activity: AuditLogEntry[]
    }>('/admin/dashboard'),
  getProperties: () => apiRequest<Property[]>('/admin/properties'),
  createProperty: (property: Record<string, unknown>) =>
    apiRequest<Property>('/admin/properties', { method: 'POST', body: { property } }),
  assignAdmin: (propertyId: number, userId: number) =>
    apiRequest<Property>(`/admin/properties/${propertyId}/admins`, { method: 'POST', body: { user_id: userId } }),
  removeAdmin: (propertyId: number, userId: number) =>
    apiRequest<Property>(`/admin/properties/${propertyId}/admins/${userId}`, { method: 'DELETE' }),
  getPropertyAdmins: () =>
    apiRequest<Array<User & { managed_properties: Array<{ id: number; name: string; code: string }> }>>(
      '/admin/property-admins',
    ),
  createPropertyAdmin: (property_admin: Record<string, unknown>) =>
    apiRequest<User & { invitation_token?: string }>('/admin/property-admins', {
      method: 'POST',
      body: { property_admin },
    }),
  getUsers: () => apiRequest<User[]>('/admin/users'),
  updateUser: (id: number, user: Record<string, unknown>) =>
    apiRequest<User>(`/admin/users/${id}`, { method: 'PATCH', body: { user } }),
  getAuditLogs: () => apiRequest<AuditLogEntry[]>('/admin/audit-logs'),
  getSettings: () => apiRequest<Array<{ id: number; key: string; value: Record<string, unknown> }>>('/admin/settings'),
  upsertSetting: (key: string, value: Record<string, unknown>) =>
    apiRequest('/admin/settings', { method: 'PUT', body: { key, value } }),
}

export const propertyApi = {
  getDashboard: () => apiRequest<Record<string, unknown>>('/dashboard'),
  getReports: (billingPeriod?: string) =>
    apiRequest<Record<string, unknown>>(billingPeriod ? `/reports?billing_period=${encodeURIComponent(billingPeriod)}` : '/reports'),
  getBuildings: () => apiRequest<Building[]>('/buildings'),
  createBuilding: (building: Record<string, unknown>) =>
    apiRequest<Building>('/buildings', { method: 'POST', body: { building } }),
  getUnits: () => apiRequest<Unit[]>('/units'),
  createUnit: (unit: Record<string, unknown>) =>
    apiRequest<Unit>('/units', { method: 'POST', body: { unit } }),
  updateUnit: (id: number, unit: Record<string, unknown>) =>
    apiRequest<Unit>(`/units/${id}`, { method: 'PATCH', body: { unit } }),
  getOccupancies: () => apiRequest<Occupancy[]>('/occupancies'),
  createOccupancy: (unitId: number, occupancy: Record<string, unknown>) =>
    apiRequest<Occupancy & { invitation_token?: string }>(`/units/${unitId}/occupancies`, {
      method: 'POST',
      body: { occupancy },
    }),
  closeOccupancy: (id: number, occupancy: Record<string, unknown>) =>
    apiRequest<Occupancy>(`/occupancies/${id}/close`, { method: 'POST', body: { occupancy } }),
  transferOccupancy: (id: number, transfer: Record<string, unknown>) =>
    apiRequest<Occupancy>(`/occupancies/${id}/transfer`, { method: 'POST', body: { transfer } }),
}

export const householdApi = {
  getHousehold: (occupancyId?: number) =>
    apiRequest<{
      user: User
      profile: Record<string, string | null>
      current_occupancy: Occupancy
      occupancies: Occupancy[]
      family_members: FamilyMember[]
    }>(occupancyId ? `/household?occupancy_id=${occupancyId}` : '/household'),
  updateProfile: (payload: Record<string, unknown>) =>
    apiRequest('/household/profile', { method: 'PATCH', body: payload }),
  getFamilyMembers: () => apiRequest<FamilyMember[]>('/family-members'),
  createFamilyMember: (family_member: Record<string, unknown>, occupancyId?: number) =>
    apiRequest<FamilyMember>('/family-members', {
      method: 'POST',
      body: { family_member, occupancy_id: occupancyId },
    }),
  updateFamilyMember: (id: number, family_member: Record<string, unknown>) =>
    apiRequest<FamilyMember>(`/family-members/${id}`, { method: 'PATCH', body: { family_member } }),
}

export const documentsApi = {
  getRequirements: () => apiRequest<DocumentRequirement[]>('/document-requirements'),
  createRequirement: (document_requirement: Record<string, unknown>) =>
    apiRequest<DocumentRequirement>('/document-requirements', { method: 'POST', body: { document_requirement } }),
  deactivateRequirement: (id: number, archive = false) =>
    apiRequest<DocumentRequirement>(`/document-requirements/${id}/deactivate`, {
      method: 'POST',
      body: archive ? { archive: true } : {},
    }),
  getRequests: () => apiRequest<DocumentRequest[]>('/document-requests'),
  submitDocument: (requestId: number, formData: FormData) =>
    apiRequest(`/document-requests/${requestId}/submit`, { method: 'POST', body: formData, isFormData: true }),
  approveSubmission: (submissionId: number, reason?: string) =>
    apiRequest(`/document-submissions/${submissionId}/approve`, { method: 'POST', body: { reason } }),
  rejectSubmission: (submissionId: number, reason: string) =>
    apiRequest(`/document-submissions/${submissionId}/reject`, { method: 'POST', body: { reason } }),
  requestResubmission: (submissionId: number, reason: string) =>
    apiRequest(`/document-submissions/${submissionId}/request-resubmission`, { method: 'POST', body: { reason } }),
}

export const policiesApi = {
  getPolicies: () => apiRequest<PolicyItem[]>('/policies'),
  createPolicy: (policy: Record<string, unknown>) =>
    apiRequest<PolicyItem>('/policies', { method: 'POST', body: { policy } }),
  publishPolicy: (id: number, policy?: Record<string, unknown>) =>
    apiRequest<PolicyItem>(`/policies/${id}/publish`, { method: 'POST', body: policy ? { policy } : {} }),
  archivePolicy: (id: number) =>
    apiRequest<PolicyItem>(`/policies/${id}/archive`, { method: 'POST' }),
  getVersions: (id: number) =>
    apiRequest<Array<{ id: number; version_number: number; title: string; body: string; effective_date: string; published_at?: string }>>(
      `/policies/${id}/versions`,
    ),
  acknowledgePolicy: (id: number) =>
    apiRequest(`/policies/${id}/acknowledgements`, { method: 'POST' }),
}

export const billingApi = {
  getBillings: () => apiRequest<Billing[]>('/billings'),
  createBilling: (billing: Record<string, unknown>) =>
    apiRequest<Billing>('/billings', { method: 'POST', body: { billing } }),
  issueBilling: (id: number) =>
    apiRequest<Billing>(`/billings/${id}/issue`, { method: 'POST' }),
  adjustBilling: (id: number, adjustment: { amount_paise: number; reason: string }) =>
    apiRequest<Billing>(`/billings/${id}/adjust`, { method: 'POST', body: { adjustment } }),
  voidBilling: (id: number, reason: string) =>
    apiRequest<Billing>(`/billings/${id}/void`, { method: 'POST', body: { reason } }),
}

export const paymentsApi = {
  getPaymentMethods: () => apiRequest<PaymentMethod[]>('/payment-methods'),
  createPaymentMethod: (formData: FormData) =>
    apiRequest<PaymentMethod>('/payment-methods', { method: 'POST', body: formData, isFormData: true }),
  updatePaymentMethod: (id: number, payment_method: Record<string, unknown>) =>
    apiRequest<PaymentMethod>(`/payment-methods/${id}`, { method: 'PATCH', body: { payment_method } }),
  getPayments: () => apiRequest<PaymentRecord[]>('/payments'),
  submitPayment: (formData: FormData) =>
    apiRequest<PaymentRecord>('/payments', { method: 'POST', body: formData, isFormData: true }),
  verifyPayment: (id: number) =>
    apiRequest<PaymentRecord>(`/payments/${id}/verify`, { method: 'POST' }),
  rejectPayment: (id: number, reason: string) =>
    apiRequest<PaymentRecord>(`/payments/${id}/reject`, { method: 'POST', body: { reason } }),
}

export const notificationsApi = {
  getNotifications: () => apiRequest<{ unread_count: number; items: NotificationItem[] }>('/notifications'),
  markRead: (id: number) => apiRequest<NotificationItem>(`/notifications/${id}/mark-read`, { method: 'POST' }),
  markAllRead: () => apiRequest('/notifications/mark-all-read', { method: 'POST' }),
}

export const aiApi = {
  getStatus: () =>
    apiRequest<{
      enabled: boolean
      provider: string | null
      model: string | null
      daily_limit: number
      used_today: number
      max_input_chars: number
      privacy_notice: string
    }>('/ai/status'),
  getFaqs: () =>
    apiRequest<Array<{ id: number; slug: string; category: string; title: string; content: string }>>('/ai/faqs'),
  chat: (message: string) =>
    apiRequest<{ reply: string; provider: string; model: string; privacy_notice: string }>('/ai/chat', {
      method: 'POST',
      body: { message },
    }),
}
