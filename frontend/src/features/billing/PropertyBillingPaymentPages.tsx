import React, { useCallback, useEffect, useState } from 'react'
import { observer } from 'mobx-react-lite'
import { billingApi, paymentsApi, propertyApi } from '../../api/endpoints'
import { ApiError } from '../../api/client'
import type { Billing, Occupancy, PaymentMethod, PaymentRecord } from '../../api/types'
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

export const BillingPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [bills, setBills] = useState<Billing[]>([])
  const [occupancies, setOccupancies] = useState<Occupancy[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [open, setOpen] = useState(false)

  const [occupancyId, setOccupancyId] = useState('')
  const [period, setPeriod] = useState(new Date().toISOString().slice(0, 7))
  const [dueDate, setDueDate] = useState(new Date(Date.now() + 10 * 86400000).toISOString().slice(0, 10))
  const [discountRupees, setDiscountRupees] = useState('0')
  const [issueNow, setIssueNow] = useState(true)
  const [items, setItems] = useState([{ description: 'Monthly Occupancy Charge', category: 'rent', quantity: 1, unitRupees: '15000' }])

  const activePropertyId = propertyStore.activePropertyId

  const load = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      const [b, o] = await Promise.all([billingApi.getBillings(), propertyApi.getOccupancies()])
      setBills(b)
      const active = o.filter((item) => item.status === 'active')
      setOccupancies(active)
      setOccupancyId((prev) =>
        active.some((item) => String(item.id) === prev) ? prev : active[0] ? String(active[0].id) : '',
      )
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load bills.')
    } finally {
      setLoading(false)
    }
  }, [])

  useEffect(() => {
    if (activePropertyId === undefined) return
    void load()
  }, [load, activePropertyId])

  const createBill = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      await billingApi.createBilling({
        occupancy_id: Number(occupancyId),
        billing_period: period,
        due_date: dueDate,
        discount_paise: Math.round(Number(discountRupees || 0) * 100),
        issue_now: issueNow,
        items: items.map((i) => ({
          description: i.description,
          category: i.category,
          quantity: Number(i.quantity),
          unit_amount_paise: Math.round(Number(i.unitRupees || 0) * 100),
        })),
      })
      uiStore.notify('Bill created successfully.', 'success')
      setOpen(false)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create bill.')
    }
  }

  const issueDraft = async (id: number) => {
    try {
      await billingApi.issueBilling(id)
      uiStore.notify('Bill issued.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to issue bill.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Household Billing"
        subtitle="Create bills with dynamic line items (totals verified server-side in integer paise)"
        actions={<button type="button" className="btn btn-primary" onClick={() => setOpen(true)}>+ Create Bill</button>}
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Bill #</th>
              <th>Unit / Household</th>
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
                <td><strong>{b.unit_number}</strong> — {b.primary_resident_name}</td>
                <td>{b.billing_period}</td>
                <td>{b.due_date}</td>
                <td><CurrencyDisplay paise={b.total_paise} /></td>
                <td><CurrencyDisplay paise={b.paid_paise} /></td>
                <td><strong><CurrencyDisplay paise={b.outstanding_paise} /></strong></td>
                <td><StatusBadge status={b.status} /></td>
                <td>
                  {b.raw_status === 'draft' && (
                    <button type="button" className="btn btn-primary btn-sm" onClick={() => issueDraft(b.id)}>
                      Issue Bill
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={open} title="Create Dynamic Bill" onClose={() => setOpen(false)}>
        <form onSubmit={createBill} className="form-grid">
          <div className="field">
            <label htmlFor="bill-occ">Active Household / Occupancy</label>
            <select id="bill-occ" value={occupancyId} onChange={(e) => setOccupancyId(e.target.value)} required>
              {occupancies.map((o) => (
                <option key={o.id} value={o.id}>Unit {o.unit_number} — {o.primary_resident.full_name}</option>
              ))}
            </select>
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="bill-period">Billing Period</label>
              <input id="bill-period" value={period} onChange={(e) => setPeriod(e.target.value)} required />
            </div>
            <div className="field">
              <label htmlFor="bill-due">Due Date</label>
              <input id="bill-due" type="date" value={dueDate} onChange={(e) => setDueDate(e.target.value)} required />
            </div>
          </div>

          <div>
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: 8 }}>
              <strong style={{ fontSize: 13 }}>Line Items</strong>
              <button
                type="button"
                className="btn btn-secondary btn-sm"
                onClick={() => setItems([...items, { description: '', category: 'utility', quantity: 1, unitRupees: '0' }])}
              >
                + Add Line Item
              </button>
            </div>
            {items.map((item, idx) => (
              <div key={idx} className="form-row-2" style={{ marginBottom: 8 }}>
                <input
                  placeholder="Description (e.g. Electricity)"
                  value={item.description}
                  onChange={(e) => {
                    const next = [...items]
                    next[idx].description = e.target.value
                    setItems(next)
                  }}
                  required
                />
                <div style={{ display: 'flex', gap: 6 }}>
                  <input
                    type="number"
                    min={1}
                    style={{ width: 65 }}
                    value={item.quantity}
                    onChange={(e) => {
                      const next = [...items]
                      next[idx].quantity = Number(e.target.value)
                      setItems(next)
                    }}
                    required
                  />
                  <input
                    type="number"
                    min={0}
                    step="0.01"
                    placeholder="Amount ₹"
                    value={item.unitRupees}
                    onChange={(e) => {
                      const next = [...items]
                      next[idx].unitRupees = e.target.value
                      setItems(next)
                    }}
                    required
                  />
                </div>
              </div>
            ))}
          </div>

          <div className="field">
            <label htmlFor="bill-disc">Discount (₹)</label>
            <input id="bill-disc" type="number" min={0} step="0.01" value={discountRupees} onChange={(e) => setDiscountRupees(e.target.value)} />
          </div>
          <label><input type="checkbox" checked={issueNow} onChange={(e) => setIssueNow(e.target.checked)} /> Issue immediately to resident</label>

          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setOpen(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Create Bill</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const PaymentSettingsPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [methods, setMethods] = useState<PaymentMethod[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [open, setOpen] = useState(false)
  const [form, setForm] = useState({ method_type: 'upi', display_name: '', upi_id: '', phone_number: '', account_name: '', instructions: '' })
  const [qrFile, setQrFile] = useState<File | null>(null)

  const activePropertyId = propertyStore.activePropertyId

  const load = useCallback(async () => {
    setLoading(true)
    setError(null)
    try {
      setMethods(await paymentsApi.getPaymentMethods())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load payment methods.')
    } finally {
      setLoading(false)
    }
  }, [])

  useEffect(() => {
    if (activePropertyId === undefined) return
    void load()
  }, [load, activePropertyId])

  const createMethod = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      const fd = new FormData()
      Object.entries(form).forEach(([k, v]) => fd.append(`payment_method[${k}]`, v))
      if (qrFile) fd.append('payment_method[qr_code]', qrFile)
      await paymentsApi.createPaymentMethod(fd)
      uiStore.notify('Payment method configured.', 'success')
      setOpen(false)
      setForm({ method_type: 'upi', display_name: '', upi_id: '', phone_number: '', account_name: '', instructions: '' })
      setQrFile(null)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create payment method.')
    }
  }

  const toggleActive = async (m: PaymentMethod) => {
    try {
      await paymentsApi.updatePaymentMethod(m.id, { active: !m.active })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to update payment method.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Payment Instructions"
        subtitle="Configure UPI IDs, private QR codes, and bank transfer details for residents"
        actions={<button type="button" className="btn btn-primary" onClick={() => setOpen(true)}>+ Add Payment Method</button>}
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      <div className="grid-2">
        {methods.map((m) => (
          <div key={m.id} className="card">
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 10 }}>
              <strong>{m.display_name}</strong>
              <StatusBadge status={m.active ? 'active' : 'inactive'} />
            </div>
            <div style={{ fontSize: 14, color: '#475569', display: 'grid', gap: 4 }}>
              <div>Type: <strong>{m.method_type.toUpperCase()}</strong></div>
              {m.upi_id && <div>UPI ID: <code>{m.upi_id}</code></div>}
              {m.account_name && <div>Account Name: {m.account_name}</div>}
              {m.phone_number && <div>Phone: {m.phone_number}</div>}
              {m.instructions && <div>Instructions: {m.instructions}</div>}
              {m.has_qr_code && m.qr_code_path && (
                <img src={m.qr_code_path} alt={`${m.display_name} QR`} style={{ maxWidth: 160, marginTop: 8, borderRadius: 8 }} />
              )}
            </div>
            <div style={{ marginTop: 12 }}>
              <button type="button" className="btn btn-secondary btn-sm" onClick={() => toggleActive(m)}>
                {m.active ? 'Deactivate' : 'Activate'}
              </button>
            </div>
          </div>
        ))}
      </div>

      <Modal open={open} title="Add Payment Method" onClose={() => setOpen(false)}>
        <form onSubmit={createMethod} className="form-grid">
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="pm-type">Method Type</label>
              <select id="pm-type" value={form.method_type} onChange={(e) => setForm({ ...form, method_type: e.target.value })}>
                <option value="upi">UPI</option>
                <option value="bank_transfer">Bank Transfer</option>
                <option value="cash">Cash</option>
                <option value="cheque">Cheque</option>
              </select>
            </div>
            <div className="field">
              <label htmlFor="pm-name">Display Name</label>
              <input id="pm-name" value={form.display_name} onChange={(e) => setForm({ ...form, display_name: e.target.value })} required />
            </div>
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="pm-upi">UPI ID</label>
              <input id="pm-upi" value={form.upi_id} onChange={(e) => setForm({ ...form, upi_id: e.target.value })} />
            </div>
            <div className="field">
              <label htmlFor="pm-acc">Account Display Name</label>
              <input id="pm-acc" value={form.account_name} onChange={(e) => setForm({ ...form, account_name: e.target.value })} />
            </div>
          </div>
          <div className="field">
            <label htmlFor="pm-inst">Instructions</label>
            <textarea id="pm-inst" rows={2} value={form.instructions} onChange={(e) => setForm({ ...form, instructions: e.target.value })} />
          </div>
          <div className="field">
            <label htmlFor="pm-qr">QR Code Image (PNG/JPG, optional)</label>
            <input id="pm-qr" type="file" accept="image/png,image/jpeg,image/webp" onChange={(e) => setQrFile(e.target.files?.[0] || null)} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setOpen(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Save Payment Method</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const PaymentVerificationPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [payments, setPayments] = useState<PaymentRecord[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [rejectTarget, setRejectTarget] = useState<PaymentRecord | null>(null)
  const [reason, setReason] = useState('')

  const load = async () => {
    setLoading(true)
    try {
      setPayments(await paymentsApi.getPayments())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load payments.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [propertyStore.activePropertyId])

  const verify = async (id: number) => {
    try {
      await paymentsApi.verifyPayment(id)
      uiStore.notify('Payment verified and bill balance updated.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Verification failed.')
    }
  }

  const reject = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!rejectTarget) return
    try {
      await paymentsApi.rejectPayment(rejectTarget.id, reason)
      uiStore.notify('Payment rejected.', 'info')
      setRejectTarget(null)
      setReason('')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Rejection failed.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Payment Verification Queue" subtitle="Verify manual resident payments before updating bill balances" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Bill #</th>
              <th>Unit / Resident</th>
              <th>Amount</th>
              <th>Reference</th>
              <th>Date</th>
              <th>Evidence</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {payments.map((p) => (
              <tr key={p.id}>
                <td><code>{p.bill_number}</code></td>
                <td><strong>{p.unit_number}</strong> — {p.submitted_by_name}</td>
                <td><strong><CurrencyDisplay paise={p.amount_paise} /></strong></td>
                <td><code>{p.transaction_reference}</code></td>
                <td>{p.payment_date}</td>
                <td>
                  {p.has_evidence && p.evidence_path ? (
                    <a href={p.evidence_path} target="_blank" rel="noreferrer">View Evidence</a>
                  ) : (
                    'None'
                  )}
                </td>
                <td><StatusBadge status={p.status} /></td>
                <td className="actions-cell">
                  {['submitted', 'under_review'].includes(p.status) && (
                    <>
                      <button type="button" className="btn btn-primary btn-sm" onClick={() => verify(p.id)}>Verify</button>
                      <button type="button" className="btn btn-danger btn-sm" onClick={() => setRejectTarget(p)}>Reject</button>
                    </>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={Boolean(rejectTarget)} title="Reject Payment" onClose={() => setRejectTarget(null)}>
        <form onSubmit={reject} className="form-grid">
          <div className="field">
            <label htmlFor="pay-rej">Rejection Reason</label>
            <textarea id="pay-rej" rows={3} value={reason} onChange={(e) => setReason(e.target.value)} required />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setRejectTarget(null)}>Cancel</button>
            <button type="submit" className="btn btn-danger">Confirm Reject</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const ReportsPage: React.FC = observer(() => {
  const { propertyStore } = useStores()
  const [report, setReport] = useState<Record<string, unknown> | null>(null)
  const [period, setPeriod] = useState('')
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    let active = true
    setError(null)
    propertyApi
      .getReports(period || undefined)
      .then((res) => {
        if (active) setReport(res)
      })
      .catch((e) => {
        if (active) setError(e instanceof ApiError ? e.message : 'Failed to load reports.')
      })
    return () => {
      active = false
    }
  }, [propertyStore.activePropertyId, period])

  if (error) return <ErrorAlert message={error} />
  if (!report) return <LoadingSpinner />

  const billing = report.billing_summary as Record<string, number>
  const occupancy = report.occupancy_summary as Record<string, number>

  return (
    <div>
      <PageHeader
        title="Property Reports"
        subtitle={`Summary for ${String(report.property_name)}`}
        actions={
          <input
            className="search-input"
            placeholder="Filter period (e.g. 2026-12)"
            value={period}
            onChange={(e) => setPeriod(e.target.value)}
          />
        }
      />
      <div className="stats-grid">
        <StatCard label="Total Units" value={occupancy.total_units} />
        <StatCard label="Active Occupancies" value={occupancy.active_occupancies} tone="accent" />
        <StatCard label="Total Billed" value={<CurrencyDisplay paise={billing.total_billed_paise} />} />
        <StatCard label="Total Collected" value={<CurrencyDisplay paise={billing.total_collected_paise} />} tone="accent" />
        <StatCard label="Total Outstanding" value={<CurrencyDisplay paise={billing.total_outstanding_paise} />} tone="warn" />
      </div>
    </div>
  )
})
