import React, { useCallback, useEffect, useState } from 'react'
import { observer } from 'mobx-react-lite'
import { billingApi, documentsApi, householdApi, paymentsApi, policiesApi, propertyApi } from '../../api/endpoints'
import { ApiError } from '../../api/client'
import type { Billing, DocumentRequest, FamilyMember, PaymentMethod, PaymentRecord, PolicyItem } from '../../api/types'
import { useStores } from '../../app/providers/StoreProvider'
import {
  CurrencyDisplay,
  ErrorAlert,
  LoadingSpinner,
  Modal,
  PageHeader,
  StatCard,
  StatusBadge,
} from '../../components/common/UiPrimitives'

export const ResidentDashboardPage: React.FC = observer(() => {
  const { propertyStore } = useStores()
  const [data, setData] = useState<Record<string, unknown> | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    let active = true
    setData(null)
    setError(null)
    propertyApi
      .getDashboard()
      .then((res) => {
        if (active) setData(res)
      })
      .catch((e) => {
        if (active) setError(e instanceof ApiError ? e.message : 'Failed to load dashboard.')
      })
    return () => {
      active = false
    }
  }, [propertyStore.activeOccupancyId])

  if (error) return <ErrorAlert message={error} />
  if (!data) return <LoadingSpinner />

  const occ = data.occupancy as Record<string, string>
  const metrics = data.metrics as Record<string, number>
  const bills = (data.outstanding_bills as Array<Record<string, unknown>>) || []
  const docs = (data.document_requests as Array<Record<string, unknown>>) || []

  return (
    <div>
      <PageHeader
        title={`Welcome home — Unit ${occ.unit_number}`}
        subtitle={`${occ.property_name}${occ.building_name ? ` · ${occ.building_name}` : ''} · Move-in: ${occ.move_in_date}`}
      />
      <div className="stats-grid">
        <StatCard label="Occupancy Status" value={occ.status} tone="accent" />
        <StatCard label="Family Members" value={metrics.family_members_count} />
        <StatCard label="Pending Documents" value={metrics.pending_documents_count} tone={metrics.pending_documents_count > 0 ? 'warn' : 'default'} />
        <StatCard label="Unacknowledged Policies" value={metrics.unacknowledged_policies_count} tone={metrics.unacknowledged_policies_count > 0 ? 'warn' : 'default'} />
        <StatCard label="Outstanding Bills" value={metrics.outstanding_bills_count} hint={<CurrencyDisplay paise={metrics.outstanding_total_paise} />} tone={metrics.outstanding_bills_count > 0 ? 'danger' : 'default'} />
        <StatCard label="Payments Pending Review" value={metrics.pending_payments_count} />
      </div>

      <div className="grid-2">
        <div className="card">
          <h2 className="card-title">Outstanding Bills</h2>
          {bills.length === 0 ? (
            <p style={{ color: '#64748b' }}>All bills are settled.</p>
          ) : (
            <table>
              <thead>
                <tr>
                  <th>Bill #</th>
                  <th>Due Date</th>
                  <th>Balance</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                {bills.map((b) => (
                  <tr key={String(b.id)}>
                    <td><code>{String(b.bill_number)}</code></td>
                    <td>{String(b.due_date)}</td>
                    <td><CurrencyDisplay paise={Number(b.outstanding_paise)} /></td>
                    <td><StatusBadge status={String(b.status)} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>

        <div className="card">
          <h2 className="card-title">Document Status</h2>
          {docs.length === 0 ? (
            <p style={{ color: '#64748b' }}>No document requests right now.</p>
          ) : (
            <table>
              <thead>
                <tr>
                  <th>Document</th>
                  <th>Due Date</th>
                  <th>Status</th>
                </tr>
              </thead>
              <tbody>
                {docs.map((d) => (
                  <tr key={String(d.id)}>
                    <td>{String(d.name)}</td>
                    <td>{d.due_date ? String(d.due_date) : '—'}</td>
                    <td><StatusBadge status={String(d.status)} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      </div>
    </div>
  )
})

export const MyHouseholdPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [data, setData] = useState<Awaited<ReturnType<typeof householdApi.getHousehold>> | null>(null)
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [memberOpen, setMemberOpen] = useState(false)
  const [memberForm, setMemberForm] = useState({ full_name: '', relationship: 'Spouse', date_of_birth: '', phone: '' })

  const load = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      setData(await householdApi.getHousehold(propertyStore.activeOccupancyId || undefined))
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load household.')
    } finally {
      setLoading(false)
    }
  }, [propertyStore.activeOccupancyId])

  useEffect(() => {
    void load()
  }, [load])

  const addFamilyMember = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      await householdApi.createFamilyMember(memberForm, data?.current_occupancy.id)
      uiStore.notify('Family member added.', 'success')
      setMemberOpen(false)
      setMemberForm({ full_name: '', relationship: 'Spouse', date_of_birth: '', phone: '' })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to add family member.')
    }
  }

  const toggleActive = async (fm: FamilyMember) => {
    try {
      await householdApi.updateFamilyMember(fm.id, { active: !fm.active })
      uiStore.notify('Family member updated.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to update family member.')
    }
  }

  if (loading) return <LoadingSpinner />
  if (!data) return <ErrorAlert message={error} />

  const canEdit = data.current_occupancy.status === 'active'

  return (
    <div>
      <PageHeader
        title="My Household & Family Members"
        subtitle={`Unit ${data.current_occupancy.unit_number} · ${data.current_occupancy.property_name}`}
        actions={
          canEdit ? (
            <button type="button" className="btn btn-primary" onClick={() => setMemberOpen(true)}>
              + Add Family Member
            </button>
          ) : undefined
        }
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card">
        <h2 className="card-title">Primary Resident</h2>
        <p><strong>{data.user.full_name}</strong> · {data.user.email} · {data.user.phone || 'No phone'}</p>
      </div>

      <div className="card table-wrap">
        <h2 className="card-title">Family Members</h2>
        <table>
          <thead>
            <tr>
              <th>Name</th>
              <th>Relationship</th>
              <th>Date of Birth</th>
              <th>Phone</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {data.family_members.map((fm) => (
              <tr key={fm.id}>
                <td><strong>{fm.full_name}</strong></td>
                <td>{fm.relationship}</td>
                <td>{fm.date_of_birth || '—'}</td>
                <td>{fm.phone || '—'}</td>
                <td><StatusBadge status={fm.active ? 'active' : 'inactive'} /></td>
                <td>
                  {canEdit && (
                    <button type="button" className="btn btn-secondary btn-sm" onClick={() => toggleActive(fm)}>
                      {fm.active ? 'Mark Inactive' : 'Reactivate'}
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={memberOpen} title="Add Family Member" onClose={() => setMemberOpen(false)}>
        <form onSubmit={addFamilyMember} className="form-grid">
          <div className="field">
            <label htmlFor="fm-name">Full Name</label>
            <input id="fm-name" value={memberForm.full_name} onChange={(e) => setMemberForm({ ...memberForm, full_name: e.target.value })} required />
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="fm-rel">Relationship</label>
              <input id="fm-rel" value={memberForm.relationship} onChange={(e) => setMemberForm({ ...memberForm, relationship: e.target.value })} required />
            </div>
            <div className="field">
              <label htmlFor="fm-dob">Date of Birth</label>
              <input id="fm-dob" type="date" value={memberForm.date_of_birth} onChange={(e) => setMemberForm({ ...memberForm, date_of_birth: e.target.value })} />
            </div>
          </div>
          <div className="field">
            <label htmlFor="fm-phone">Phone (optional)</label>
            <input id="fm-phone" value={memberForm.phone} onChange={(e) => setMemberForm({ ...memberForm, phone: e.target.value })} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setMemberOpen(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Add Member</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const ResidentDocumentsPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [requests, setRequests] = useState<DocumentRequest[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [uploadTarget, setUploadTarget] = useState<DocumentRequest | null>(null)
  const [file, setFile] = useState<File | null>(null)
  const [notes, setNotes] = useState('')

  const load = async () => {
    setLoading(true)
    try {
      setRequests(await documentsApi.getRequests())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load document requests.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [propertyStore.activeOccupancyId])

  const upload = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!uploadTarget || !file) return
    try {
      const fd = new FormData()
      fd.append('file', file)
      if (notes) fd.append('notes', notes)
      await documentsApi.submitDocument(uploadTarget.id, fd)
      uiStore.notify('Document uploaded successfully.', 'success')
      setUploadTarget(null)
      setFile(null)
      setNotes('')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Upload failed.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Required & Submitted Documents" subtitle="Upload requested documents for yourself and eligible family members" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Document</th>
              <th>Applies To</th>
              <th>Due Date</th>
              <th>Status</th>
              <th>Latest Submission &amp; Feedback</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {requests.map((r) => {
              const latest = r.submissions[0]
              const latestReview = latest?.reviews[0]
              return (
                <tr key={r.id}>
                  <td>
                    <strong>{r.requirement.name}</strong>
                    <div style={{ fontSize: 12, color: '#64748b' }}>
                      Formats: {r.requirement.allowed_formats.join(', ')}
                    </div>
                  </td>
                  <td>{r.target_name}</td>
                  <td>{r.due_date || '—'}</td>
                  <td><StatusBadge status={r.status} /></td>
                  <td>
                    {latest ? (
                      <div>
                        <a href={latest.download_path} target="_blank" rel="noreferrer">
                          v{latest.version_number}: {latest.original_filename}
                        </a>
                        {latestReview?.reason && (
                          <div style={{ fontSize: 12, color: '#b91c1c' }}>Note: {latestReview.reason}</div>
                        )}
                      </div>
                    ) : (
                      'Not uploaded yet'
                    )}
                  </td>
                  <td>
                    {r.status !== 'waived' && r.status !== 'approved' && (
                      <button type="button" className="btn btn-primary btn-sm" onClick={() => setUploadTarget(r)}>
                        {latest ? 'Upload New Version' : 'Upload Document'}
                      </button>
                    )}
                  </td>
                </tr>
              )
            })}
          </tbody>
        </table>
      </div>

      <Modal open={Boolean(uploadTarget)} title={`Upload: ${uploadTarget?.requirement.name}`} onClose={() => setUploadTarget(null)}>
        <form onSubmit={upload} className="form-grid">
          <div className="field">
            <label htmlFor="doc-file">File ({uploadTarget?.requirement.allowed_formats.join(', ')})</label>
            <input id="doc-file" type="file" onChange={(e) => setFile(e.target.files?.[0] || null)} required />
          </div>
          <div className="field">
            <label htmlFor="doc-notes">Notes (optional)</label>
            <input id="doc-notes" value={notes} onChange={(e) => setNotes(e.target.value)} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setUploadTarget(null)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Upload</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const ResidentPoliciesPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [policies, setPolicies] = useState<PolicyItem[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const activeOccupancyId = propertyStore.activeOccupancyId

  const load = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      setPolicies(await policiesApi.getPolicies())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load policies.')
    } finally {
      setLoading(false)
    }
  }, [])

  useEffect(() => {
    if (activeOccupancyId === undefined) return
    void load()
  }, [load, activeOccupancyId])

  const acknowledge = async (id: number) => {
    try {
      await policiesApi.acknowledgePolicy(id)
      uiStore.notify('Policy acknowledged.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to acknowledge policy.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Property Policies" subtitle="Review published property rules and acknowledge required policies" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      <div className="form-grid">
        {policies.map((p) => (
          <div key={p.id} className="card">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
              <div>
                <h2 className="card-title" style={{ marginBottom: 2 }}>{p.title}</h2>
                <div style={{ fontSize: 12, color: '#64748b' }}>
                  Version {p.current_version?.version_number} · Effective {p.current_version?.effective_date}
                </div>
              </div>
              {p.current_version?.acknowledged_at ? (
                <StatusBadge status="approved" />
              ) : p.requires_acknowledgement ? (
                <button type="button" className="btn btn-primary btn-sm" onClick={() => acknowledge(p.id)}>
                  Acknowledge Policy
                </button>
              ) : null}
            </div>
            <p style={{ whiteSpace: 'pre-wrap', margin: 0 }}>{p.current_version?.body}</p>
          </div>
        ))}
      </div>
    </div>
  )
})

export const ResidentBillingPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [bills, setBills] = useState<Billing[]>([])
  const [methods, setMethods] = useState<PaymentMethod[]>([])
  const [payments, setPayments] = useState<PaymentRecord[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [payBill, setPayBill] = useState<Billing | null>(null)

  const [payForm, setPayForm] = useState({
    payment_method_id: '',
    amount_rupees: '',
    transaction_reference: '',
    payment_date: new Date().toISOString().slice(0, 10),
    resident_notes: '',
  })
  const [evidenceFile, setEvidenceFile] = useState<File | null>(null)

  const load = async () => {
    setLoading(true)
    try {
      const [b, m, p] = await Promise.all([
        billingApi.getBillings(),
        paymentsApi.getPaymentMethods(),
        paymentsApi.getPayments(),
      ])
      setBills(b)
      setMethods(m)
      setPayments(p)
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load billing details.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [propertyStore.activeOccupancyId])

  const submitPayment = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!payBill) return
    try {
      const fd = new FormData()
      fd.append('payment[billing_id]', String(payBill.id))
      if (payForm.payment_method_id) fd.append('payment[payment_method_id]', payForm.payment_method_id)
      fd.append('payment[amount_paise]', String(Math.round(Number(payForm.amount_rupees) * 100)))
      fd.append('payment[transaction_reference]', payForm.transaction_reference)
      fd.append('payment[payment_date]', payForm.payment_date)
      if (payForm.resident_notes) fd.append('payment[resident_notes]', payForm.resident_notes)
      if (evidenceFile) fd.append('payment[evidence]', evidenceFile)

      await paymentsApi.submitPayment(fd)
      uiStore.notify('Payment confirmation submitted for admin verification.', 'success')
      setPayBill(null)
      setEvidenceFile(null)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Payment submission failed.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Bills & Manual Payments" subtitle="View itemized bills, property payment instructions, and payment verification statuses" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      {methods.length > 0 && (
        <div className="card">
          <h2 className="card-title">Payment Instructions</h2>
          <div className="grid-2">
            {methods.map((m) => (
              <div key={m.id} style={{ padding: 12, border: '1px solid #e2e8f0', borderRadius: 8 }}>
                <strong>{m.display_name}</strong> ({m.method_type.toUpperCase()})
                {m.upi_id && <div>UPI ID: <code>{m.upi_id}</code></div>}
                {m.account_name && <div>Account: {m.account_name}</div>}
                {m.instructions && <div style={{ fontSize: 13, color: '#475569' }}>{m.instructions}</div>}
                {m.has_qr_code && m.qr_code_path && (
                  <img src={m.qr_code_path} alt={m.display_name} style={{ maxWidth: 140, marginTop: 8 }} />
                )}
              </div>
            ))}
          </div>
        </div>
      )}

      <div className="card table-wrap">
        <h2 className="card-title">My Bills</h2>
        <table>
          <thead>
            <tr>
              <th>Bill #</th>
              <th>Period</th>
              <th>Due Date</th>
              <th>Total</th>
              <th>Paid</th>
              <th>Outstanding</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {bills.map((b) => (
              <tr key={b.id}>
                <td><code>{b.bill_number}</code></td>
                <td>{b.billing_period}</td>
                <td>{b.due_date}</td>
                <td><CurrencyDisplay paise={b.total_paise} /></td>
                <td><CurrencyDisplay paise={b.paid_paise} /></td>
                <td><strong><CurrencyDisplay paise={b.outstanding_paise} /></strong></td>
                <td><StatusBadge status={b.status} /></td>
                <td>
                  {b.outstanding_paise > 0 && b.raw_status !== 'void' && (
                    <button
                      type="button"
                      className="btn btn-primary btn-sm"
                      onClick={() => {
                        setPayBill(b)
                        setPayForm({
                          payment_method_id: methods[0]?.id ? String(methods[0].id) : '',
                          amount_rupees: String((b.outstanding_paise / 100).toFixed(2)),
                          transaction_reference: '',
                          payment_date: new Date().toISOString().slice(0, 10),
                          resident_notes: '',
                        })
                      }}
                    >
                      Submit Payment
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <div className="card table-wrap">
        <h2 className="card-title">Submitted Payments</h2>
        <table>
          <thead>
            <tr>
              <th>Bill #</th>
              <th>Amount</th>
              <th>Reference</th>
              <th>Date</th>
              <th>Status</th>
              <th>Notes / Reason</th>
            </tr>
          </thead>
          <tbody>
            {payments.map((p) => (
              <tr key={p.id}>
                <td><code>{p.bill_number}</code></td>
                <td><CurrencyDisplay paise={p.amount_paise} /></td>
                <td><code>{p.transaction_reference}</code></td>
                <td>{p.payment_date}</td>
                <td><StatusBadge status={p.status} /></td>
                <td>{p.rejection_reason || p.resident_notes || '—'}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={Boolean(payBill)} title={`Submit Payment — ${payBill?.bill_number}`} onClose={() => setPayBill(null)}>
        <form onSubmit={submitPayment} className="form-grid">
          <div className="field">
            <label htmlFor="pay-method">Payment Method</label>
            <select id="pay-method" value={payForm.payment_method_id} onChange={(e) => setPayForm({ ...payForm, payment_method_id: e.target.value })}>
              {methods.map((m) => (
                <option key={m.id} value={m.id}>{m.display_name}</option>
              ))}
            </select>
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="pay-amt">Amount Paid (₹)</label>
              <input id="pay-amt" type="number" step="0.01" min="1" value={payForm.amount_rupees} onChange={(e) => setPayForm({ ...payForm, amount_rupees: e.target.value })} required />
            </div>
            <div className="field">
              <label htmlFor="pay-date">Payment Date</label>
              <input id="pay-date" type="date" value={payForm.payment_date} onChange={(e) => setPayForm({ ...payForm, payment_date: e.target.value })} required />
            </div>
          </div>
          <div className="field">
            <label htmlFor="pay-ref">Transaction Reference / UTR</label>
            <input id="pay-ref" value={payForm.transaction_reference} onChange={(e) => setPayForm({ ...payForm, transaction_reference: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="pay-ev">Payment Evidence (optional screenshot/PDF)</label>
            <input id="pay-ev" type="file" onChange={(e) => setEvidenceFile(e.target.files?.[0] || null)} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setPayBill(null)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Submit Confirmation</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})
