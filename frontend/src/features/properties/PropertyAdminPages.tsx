import React, { useEffect, useState } from 'react'
import { observer } from 'mobx-react-lite'
import { documentsApi, policiesApi, propertyApi } from '../../api/endpoints'
import { ApiError } from '../../api/client'
import type { Building, DocumentRequest, DocumentRequirement, Occupancy, PolicyItem, Unit } from '../../api/types'
import { useStores } from '../../app/providers/StoreProvider'
import {
  ConfirmDialog,
  CurrencyDisplay,
  EmptyState,
  ErrorAlert,
  LoadingSpinner,
  Modal,
  PageHeader,
  StatCard,
  StatusBadge,
} from '../../components/common/UiPrimitives'

export const PropertyDashboardPage: React.FC = observer(() => {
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
  }, [propertyStore.activePropertyId])

  if (error) return <ErrorAlert message={error} />
  if (!data) return <LoadingSpinner />

  const metrics = data.metrics as Record<string, number>
  const prop = data.property as { name: string; code: string }
  const activities = (data.recent_activities as Array<Record<string, unknown>>) || []

  return (
    <div>
      <PageHeader title={`${prop.name} Dashboard`} subtitle={`Property code: ${prop.code}`} />
      <div className="stats-grid">
        <StatCard label="Total Units" value={metrics.total_units} />
        <StatCard label="Occupied Units" value={metrics.occupied_units} tone="accent" />
        <StatCard label="Available Units" value={metrics.available_units} />
        <StatCard label="Active Households" value={metrics.active_households} />
        <StatCard label="Pending Doc Reviews" value={metrics.pending_document_reviews} tone={metrics.pending_document_reviews > 0 ? 'warn' : 'default'} />
        <StatCard label="Outstanding Bills" value={metrics.outstanding_bills_count} hint={<CurrencyDisplay paise={metrics.outstanding_total_paise} />} />
        <StatCard label="Overdue Bills" value={metrics.overdue_bills_count} tone={metrics.overdue_bills_count > 0 ? 'danger' : 'default'} />
        <StatCard label="Payments to Verify" value={metrics.payments_awaiting_verification} tone={metrics.payments_awaiting_verification > 0 ? 'warn' : 'default'} />
      </div>

      <div className="card">
        <h2 className="card-title">Recent Property Activities</h2>
        {activities.length === 0 ? (
          <EmptyState title="No recent activities" description="Operations performed on this property will appear here." />
        ) : (
          <div className="table-wrap">
            <table>
              <thead>
                <tr>
                  <th>Time</th>
                  <th>Action</th>
                  <th>Resource</th>
                </tr>
              </thead>
              <tbody>
                {activities.map((a) => (
                  <tr key={String(a.id)}>
                    <td>{new Date(String(a.created_at)).toLocaleString()}</td>
                    <td><code>{String(a.action)}</code></td>
                    <td>{String(a.resource_type)} #{String(a.resource_id)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  )
})

export const BuildingsUnitsPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [buildings, setBuildings] = useState<Building[]>([])
  const [units, setUnits] = useState<Unit[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [search, setSearch] = useState('')
  const [statusFilter, setStatusFilter] = useState('all')

  const [bModal, setBModal] = useState(false)
  const [uModal, setUModal] = useState(false)
  const [assignUnit, setAssignUnit] = useState<Unit | null>(null)
  const [inviteToken, setInviteToken] = useState<string | null>(null)

  const [bForm, setBForm] = useState({ name: '', code: '', floors_count: '4' })
  const [uForm, setUForm] = useState({ building_id: '', unit_number: '', unit_type: 'flat', floor: '1', description: '' })
  const [occForm, setOccForm] = useState({ move_in_date: new Date().toISOString().slice(0, 10), full_name: '', email: '', phone: '', password: '' })

  const load = async () => {
    setLoading(true)
    try {
      const [b, u] = await Promise.all([propertyApi.getBuildings(), propertyApi.getUnits()])
      setBuildings(b)
      setUnits(u)
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load buildings and units.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [propertyStore.activePropertyId])

  const createBuilding = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      await propertyApi.createBuilding({ ...bForm, floors_count: bForm.floors_count ? Number(bForm.floors_count) : null })
      uiStore.notify('Building created.', 'success')
      setBModal(false)
      setBForm({ name: '', code: '', floors_count: '4' })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create building.')
    }
  }

  const createUnit = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      await propertyApi.createUnit({
        ...uForm,
        building_id: uForm.building_id ? Number(uForm.building_id) : null,
        floor: uForm.floor ? Number(uForm.floor) : null,
      })
      uiStore.notify('Unit created.', 'success')
      setUModal(false)
      setUForm({ building_id: '', unit_number: '', unit_type: 'flat', floor: '1', description: '' })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create unit.')
    }
  }

  const assignHousehold = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!assignUnit) return
    try {
      const res = await propertyApi.createOccupancy(assignUnit.id, {
        move_in_date: occForm.move_in_date,
        resident: {
          full_name: occForm.full_name,
          email: occForm.email,
          phone: occForm.phone,
          password: occForm.password || undefined,
        },
      })
      if (res.invitation_token) {
        setInviteToken(`Resident invitation token for ${occForm.email}: ${res.invitation_token}`)
      }
      uiStore.notify('Household assigned to unit.', 'success')
      setAssignUnit(null)
      setOccForm({ move_in_date: new Date().toISOString().slice(0, 10), full_name: '', email: '', phone: '', password: '' })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to assign household.')
    }
  }

  const filteredUnits = units.filter((u) => {
    const matchesSearch = u.unit_number.toLowerCase().includes(search.toLowerCase()) ||
      (u.primary_resident_name || '').toLowerCase().includes(search.toLowerCase())
    const matchesStatus = statusFilter === 'all' || u.occupancy_status === statusFilter
    return matchesSearch && matchesStatus
  })

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Buildings & Units"
        subtitle="Manage optional buildings/blocks and rentable residential units"
        actions={
          <>
            <button type="button" className="btn btn-secondary" onClick={() => setBModal(true)}>+ Add Building</button>
            <button type="button" className="btn btn-primary" onClick={() => setUModal(true)}>+ Add Unit</button>
          </>
        }
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      {inviteToken && <div className="alert alert-info">{inviteToken}</div>}

      <div className="card">
        <h2 className="card-title">Buildings / Blocks ({buildings.length})</h2>
        {buildings.length === 0 ? (
          <p style={{ color: '#64748b', margin: 0 }}>No buildings added. Units can exist directly under the property.</p>
        ) : (
          <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap' }}>
            {buildings.map((b) => (
              <div key={b.id} className="badge badge-indigo" style={{ padding: '6px 12px' }}>
                {b.name} {b.floors_count ? `(${b.floors_count} floors)` : ''}
              </div>
            ))}
          </div>
        )}
      </div>

      <div className="card">
        <div className="toolbar">
          <input
            className="search-input"
            placeholder="Search unit or resident..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
          />
          <select className="property-select" value={statusFilter} onChange={(e) => setStatusFilter(e.target.value)}>
            <option value="all">All Statuses</option>
            <option value="available">Available</option>
            <option value="occupied">Occupied</option>
            <option value="reserved">Reserved</option>
            <option value="maintenance">Maintenance</option>
          </select>
        </div>

        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Unit</th>
                <th>Building</th>
                <th>Type</th>
                <th>Floor</th>
                <th>Status</th>
                <th>Current Household</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {filteredUnits.map((u) => (
                <tr key={u.id}>
                  <td><strong>{u.unit_number}</strong></td>
                  <td>{u.building_name || '—'}</td>
                  <td>{u.unit_type}</td>
                  <td>{u.floor ?? '—'}</td>
                  <td><StatusBadge status={u.occupancy_status} /></td>
                  <td>{u.primary_resident_name || '—'}</td>
                  <td>
                    {u.occupancy_status === 'available' || u.occupancy_status === 'reserved' ? (
                      <button type="button" className="btn btn-primary btn-sm" onClick={() => setAssignUnit(u)}>
                        Assign Household
                      </button>
                    ) : (
                      <span style={{ fontSize: 12, color: '#64748b' }}>Active occupancy #{u.active_occupancy_id}</span>
                    )}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      <Modal open={bModal} title="Add Building / Block" onClose={() => setBModal(false)}>
        <form onSubmit={createBuilding} className="form-grid">
          <div className="field">
            <label htmlFor="b-name">Building Name</label>
            <input id="b-name" value={bForm.name} onChange={(e) => setBForm({ ...bForm, name: e.target.value })} required />
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="b-code">Code</label>
              <input id="b-code" value={bForm.code} onChange={(e) => setBForm({ ...bForm, code: e.target.value })} />
            </div>
            <div className="field">
              <label htmlFor="b-floors">Floors</label>
              <input id="b-floors" type="number" min={1} value={bForm.floors_count} onChange={(e) => setBForm({ ...bForm, floors_count: e.target.value })} />
            </div>
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setBModal(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Create Building</button>
          </div>
        </form>
      </Modal>

      <Modal open={uModal} title="Add Unit" onClose={() => setUModal(false)}>
        <form onSubmit={createUnit} className="form-grid">
          <div className="field">
            <label htmlFor="u-bldg">Building (optional)</label>
            <select id="u-bldg" value={uForm.building_id} onChange={(e) => setUForm({ ...uForm, building_id: e.target.value })}>
              <option value="">No Building / Independent</option>
              {buildings.map((b) => (
                <option key={b.id} value={b.id}>{b.name}</option>
              ))}
            </select>
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="u-num">Unit Number / Name</label>
              <input id="u-num" value={uForm.unit_number} onChange={(e) => setUForm({ ...uForm, unit_number: e.target.value })} required />
            </div>
            <div className="field">
              <label htmlFor="u-type">Unit Type</label>
              <select id="u-type" value={uForm.unit_type} onChange={(e) => setUForm({ ...uForm, unit_type: e.target.value })}>
                <option value="flat">Flat</option>
                <option value="apartment">Apartment</option>
                <option value="house">House</option>
                <option value="room">Room</option>
                <option value="commercial">Commercial</option>
                <option value="other">Other</option>
              </select>
            </div>
          </div>
          <div className="field">
            <label htmlFor="u-floor">Floor</label>
            <input id="u-floor" type="number" value={uForm.floor} onChange={(e) => setUForm({ ...uForm, floor: e.target.value })} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setUModal(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Create Unit</button>
          </div>
        </form>
      </Modal>

      <Modal open={Boolean(assignUnit)} title={`Assign Household to Unit ${assignUnit?.unit_number}`} onClose={() => setAssignUnit(null)}>
        <form onSubmit={assignHousehold} className="form-grid">
          <div className="field">
            <label htmlFor="occ-date">Move-in Date</label>
            <input id="occ-date" type="date" value={occForm.move_in_date} onChange={(e) => setOccForm({ ...occForm, move_in_date: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="res-name">Primary Resident Name</label>
            <input id="res-name" value={occForm.full_name} onChange={(e) => setOccForm({ ...occForm, full_name: e.target.value })} required />
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="res-email">Primary Resident Email</label>
              <input id="res-email" type="email" value={occForm.email} onChange={(e) => setOccForm({ ...occForm, email: e.target.value })} required />
            </div>
            <div className="field">
              <label htmlFor="res-phone">Phone</label>
              <input id="res-phone" value={occForm.phone} onChange={(e) => setOccForm({ ...occForm, phone: e.target.value })} />
            </div>
          </div>
          <div className="field">
            <label htmlFor="res-pass">Initial Password (optional — leave blank for invitation link)</label>
            <input id="res-pass" type="password" value={occForm.password} onChange={(e) => setOccForm({ ...occForm, password: e.target.value })} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setAssignUnit(null)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Assign Household</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const OccupanciesPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [occupancies, setOccupancies] = useState<Occupancy[]>([])
  const [units, setUnits] = useState<Unit[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [closeTarget, setCloseTarget] = useState<Occupancy | null>(null)
  const [transferTarget, setTransferTarget] = useState<Occupancy | null>(null)

  const [closeForm, setCloseForm] = useState({ move_out_date: new Date().toISOString().slice(0, 10), reason: '', next_unit_status: 'available' })
  const [transferForm, setTransferForm] = useState({ destination_unit_id: '', transfer_date: new Date().toISOString().slice(0, 10), reason: '' })

  const load = async () => {
    setLoading(true)
    try {
      const [occ, u] = await Promise.all([propertyApi.getOccupancies(), propertyApi.getUnits()])
      setOccupancies(occ)
      setUnits(u)
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load occupancies.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [propertyStore.activePropertyId])

  const availableUnits = units.filter((u) => ['available', 'reserved'].includes(u.occupancy_status))

  const handleClose = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!closeTarget) return
    try {
      await propertyApi.closeOccupancy(closeTarget.id, closeForm)
      uiStore.notify('Occupancy closed and historical records preserved.', 'success')
      setCloseTarget(null)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to close occupancy.')
    }
  }

  const handleTransfer = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!transferTarget) return
    try {
      await propertyApi.transferOccupancy(transferTarget.id, {
        ...transferForm,
        destination_unit_id: Number(transferForm.destination_unit_id),
      })
      uiStore.notify('Household transferred to new unit.', 'success')
      setTransferTarget(null)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to transfer household.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Households & Occupancies" subtitle="Track active and historical household unit occupancies" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Unit</th>
              <th>Primary Resident</th>
              <th>Family Members</th>
              <th>Move-in</th>
              <th>Move-out</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {occupancies.map((o) => (
              <tr key={o.id}>
                <td><strong>{o.unit_number}</strong> {o.building_name ? `(${o.building_name})` : ''}</td>
                <td>
                  <div>{o.primary_resident.full_name}</div>
                  <div style={{ fontSize: 12, color: '#64748b' }}>{o.primary_resident.email}</div>
                </td>
                <td>{o.family_members_count}</td>
                <td>{o.move_in_date}</td>
                <td>{o.move_out_date || '—'}</td>
                <td><StatusBadge status={o.status} /></td>
                <td className="actions-cell">
                  {o.status === 'active' && (
                    <>
                      <button
                        type="button"
                        className="btn btn-secondary btn-sm"
                        onClick={() => {
                          setTransferTarget(o)
                          setTransferForm({
                            destination_unit_id: availableUnits[0]?.id ? String(availableUnits[0].id) : '',
                            transfer_date: new Date().toISOString().slice(0, 10),
                            reason: '',
                          })
                        }}
                      >
                        Transfer Unit
                      </button>
                      <button type="button" className="btn btn-danger btn-sm" onClick={() => setCloseTarget(o)}>
                        Close Occupancy
                      </button>
                    </>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={Boolean(closeTarget)} title={`Close Occupancy — Unit ${closeTarget?.unit_number}`} onClose={() => setCloseTarget(null)}>
        <form onSubmit={handleClose} className="form-grid">
          <div className="field">
            <label htmlFor="close-date">Move-out Date</label>
            <input id="close-date" type="date" value={closeForm.move_out_date} onChange={(e) => setCloseForm({ ...closeForm, move_out_date: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="close-unit-status">Next Unit Status</label>
            <select id="close-unit-status" value={closeForm.next_unit_status} onChange={(e) => setCloseForm({ ...closeForm, next_unit_status: e.target.value })}>
              <option value="available">Available</option>
              <option value="maintenance">Maintenance</option>
              <option value="reserved">Reserved</option>
            </select>
          </div>
          <div className="field">
            <label htmlFor="close-reason">Move-out Reason (optional)</label>
            <textarea id="close-reason" rows={2} value={closeForm.reason} onChange={(e) => setCloseForm({ ...closeForm, reason: e.target.value })} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setCloseTarget(null)}>Cancel</button>
            <button type="submit" className="btn btn-danger">Confirm Close Occupancy</button>
          </div>
        </form>
      </Modal>

      <Modal open={Boolean(transferTarget)} title={`Transfer Household from Unit ${transferTarget?.unit_number}`} onClose={() => setTransferTarget(null)}>
        <form onSubmit={handleTransfer} className="form-grid">
          <div className="field">
            <label htmlFor="tr-unit">Destination Unit</label>
            <select id="tr-unit" value={transferForm.destination_unit_id} onChange={(e) => setTransferForm({ ...transferForm, destination_unit_id: e.target.value })} required>
              {availableUnits.map((u) => (
                <option key={u.id} value={u.id}>{u.unit_number} ({u.unit_type})</option>
              ))}
            </select>
          </div>
          <div className="field">
            <label htmlFor="tr-date">Transfer Date</label>
            <input id="tr-date" type="date" value={transferForm.transfer_date} onChange={(e) => setTransferForm({ ...transferForm, transfer_date: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="tr-reason">Notes / Reason</label>
            <input id="tr-reason" value={transferForm.reason} onChange={(e) => setTransferForm({ ...transferForm, reason: e.target.value })} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setTransferTarget(null)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Confirm Transfer</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const DocumentRequirementsPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [reqs, setReqs] = useState<DocumentRequirement[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [open, setOpen] = useState(false)
  const [form, setForm] = useState({
    name: '',
    description: '',
    target_type: 'primary_resident',
    required: true,
    review_required: true,
    deadline: '',
    renewal_interval_days: '',
  })

  const load = async () => {
    setLoading(true)
    try {
      setReqs(await documentsApi.getRequirements())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load document requirements.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [propertyStore.activePropertyId])

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      await documentsApi.createRequirement({
        ...form,
        deadline: form.deadline || null,
        renewal_interval_days: form.renewal_interval_days ? Number(form.renewal_interval_days) : null,
      })
      uiStore.notify('Document requirement created and requests generated.', 'success')
      setOpen(false)
      setForm({ name: '', description: '', target_type: 'primary_resident', required: true, review_required: true, deadline: '', renewal_interval_days: '' })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create requirement.')
    }
  }

  const handleArchive = async (id: number) => {
    try {
      await documentsApi.deactivateRequirement(id, true)
      uiStore.notify('Requirement archived.', 'info')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to archive requirement.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Document Requirements"
        subtitle="Dynamically configure required household, resident, and family member documents"
        actions={<button type="button" className="btn btn-primary" onClick={() => setOpen(true)}>+ New Requirement</button>}
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Document</th>
              <th>Applies To</th>
              <th>Required</th>
              <th>Approval</th>
              <th>Deadline</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {reqs.map((r) => (
              <tr key={r.id}>
                <td>
                  <strong>{r.name}</strong>
                  {r.description && <div style={{ fontSize: 12, color: '#64748b' }}>{r.description}</div>}
                </td>
                <td>{r.target_type.replace(/_/g, ' ')}</td>
                <td>{r.required ? 'Yes' : 'Optional'}</td>
                <td>{r.review_required ? 'Admin Review' : 'Auto-Approved'}</td>
                <td>{r.deadline || '—'}</td>
                <td><StatusBadge status={r.status} /></td>
                <td>
                  {r.status === 'active' && (
                    <button type="button" className="btn btn-secondary btn-sm" onClick={() => handleArchive(r.id)}>
                      Archive
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={open} title="New Document Requirement" onClose={() => setOpen(false)}>
        <form onSubmit={handleCreate} className="form-grid">
          <div className="field">
            <label htmlFor="dr-name">Document Name</label>
            <input id="dr-name" placeholder="e.g. Aadhaar Card, Police Verification" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="dr-desc">Instructions / Description</label>
            <textarea id="dr-desc" rows={2} value={form.description} onChange={(e) => setForm({ ...form, description: e.target.value })} />
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="dr-target">Applies To</label>
              <select id="dr-target" value={form.target_type} onChange={(e) => setForm({ ...form, target_type: e.target.value })}>
                <option value="primary_resident">Primary Resident</option>
                <option value="family_member">Every Family Member</option>
                <option value="household">Household</option>
              </select>
            </div>
            <div className="field">
              <label htmlFor="dr-deadline">Deadline (optional)</label>
              <input id="dr-deadline" type="date" value={form.deadline} onChange={(e) => setForm({ ...form, deadline: e.target.value })} />
            </div>
          </div>
          <div style={{ display: 'flex', gap: 18 }}>
            <label><input type="checkbox" checked={form.required} onChange={(e) => setForm({ ...form, required: e.target.checked })} /> Mandatory</label>
            <label><input type="checkbox" checked={form.review_required} onChange={(e) => setForm({ ...form, review_required: e.target.checked })} /> Require Admin Review</label>
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setOpen(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Create Requirement</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const DocumentReviewsPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [requests, setRequests] = useState<DocumentRequest[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [rejectTarget, setRejectTarget] = useState<{ submissionId: number; mode: 'reject' | 'resubmit' } | null>(null)
  const [reason, setReason] = useState('')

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
  }, [propertyStore.activePropertyId])

  const approve = async (submissionId: number) => {
    try {
      await documentsApi.approveSubmission(submissionId)
      uiStore.notify('Document approved.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to approve document.')
    }
  }

  const submitRejectOrResubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!rejectTarget) return
    try {
      if (rejectTarget.mode === 'reject') {
        await documentsApi.rejectSubmission(rejectTarget.submissionId, reason)
        uiStore.notify('Document rejected.', 'info')
      } else {
        await documentsApi.requestResubmission(rejectTarget.submissionId, reason)
        uiStore.notify('Resubmission requested.', 'info')
      }
      setRejectTarget(null)
      setReason('')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to submit review decision.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Document Review" subtitle="Inspect private resident document submissions and maintain review history" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Unit / Household</th>
              <th>Document</th>
              <th>Target</th>
              <th>Status</th>
              <th>Latest Version</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {requests.map((r) => {
              const latest = r.submissions[0]
              return (
                <tr key={r.id}>
                  <td><strong>{r.unit_number}</strong> — {r.primary_resident_name}</td>
                  <td>{r.requirement.name}</td>
                  <td>{r.target_name}</td>
                  <td><StatusBadge status={r.status} /></td>
                  <td>
                    {latest ? (
                      <div>
                        <a href={latest.download_path} target="_blank" rel="noreferrer">
                          v{latest.version_number}: {latest.original_filename}
                        </a>
                        <div style={{ fontSize: 11, color: '#64748b' }}>
                          {r.submissions.length} version(s) stored
                        </div>
                      </div>
                    ) : (
                      'Not uploaded'
                    )}
                  </td>
                  <td className="actions-cell">
                    {latest && ['submitted', 'under_review'].includes(latest.status) && (
                      <>
                        <button type="button" className="btn btn-primary btn-sm" onClick={() => approve(latest.id)}>
                          Approve
                        </button>
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          onClick={() => setRejectTarget({ submissionId: latest.id, mode: 'resubmit' })}
                        >
                          Request Resubmission
                        </button>
                        <button
                          type="button"
                          className="btn btn-danger btn-sm"
                          onClick={() => setRejectTarget({ submissionId: latest.id, mode: 'reject' })}
                        >
                          Reject
                        </button>
                      </>
                    )}
                  </td>
                </tr>
              )
            })}
          </tbody>
        </table>
      </div>

      <Modal
        open={Boolean(rejectTarget)}
        title={rejectTarget?.mode === 'reject' ? 'Reject Document' : 'Request Resubmission'}
        onClose={() => setRejectTarget(null)}
      >
        <form onSubmit={submitRejectOrResubmit} className="form-grid">
          <div className="field">
            <label htmlFor="rej-reason">Reason</label>
            <textarea id="rej-reason" rows={3} value={reason} onChange={(e) => setReason(e.target.value)} required />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setRejectTarget(null)}>Cancel</button>
            <button type="submit" className="btn btn-danger">Submit Decision</button>
          </div>
        </form>
      </Modal>
    </div>
  )
})

export const PoliciesPage: React.FC = observer(() => {
  const { propertyStore, uiStore } = useStores()
  const [policies, setPolicies] = useState<PolicyItem[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [open, setOpen] = useState(false)
  const [confirmArchive, setConfirmArchive] = useState<PolicyItem | null>(null)
  const [form, setForm] = useState({ title: '', category: 'property_rules', body: '', effective_date: new Date().toISOString().slice(0, 10), requires_acknowledgement: true })

  const load = async () => {
    setLoading(true)
    setError(null)
    try {
      setPolicies(await policiesApi.getPolicies())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load policies.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [propertyStore.activePropertyId])

  const create = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      await policiesApi.createPolicy(form)
      uiStore.notify('Draft policy created.', 'success')
      setOpen(false)
      setForm({ title: '', category: 'property_rules', body: '', effective_date: new Date().toISOString().slice(0, 10), requires_acknowledgement: true })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create policy.')
    }
  }

  const publish = async (id: number) => {
    try {
      await policiesApi.publishPolicy(id)
      uiStore.notify('Policy published to residents.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to publish policy.')
    }
  }

  const archive = async () => {
    if (!confirmArchive) return
    try {
      await policiesApi.archivePolicy(confirmArchive.id)
      uiStore.notify('Policy archived.', 'info')
      setConfirmArchive(null)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to archive policy.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Property Policies"
        subtitle="Create, version, publish, and archive property rules"
        actions={<button type="button" className="btn btn-primary" onClick={() => setOpen(true)}>+ New Policy</button>}
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Title</th>
              <th>Category</th>
              <th>Version</th>
              <th>Effective Date</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {policies.map((p) => (
              <tr key={p.id}>
                <td><strong>{p.title}</strong></td>
                <td>{p.category.replace(/_/g, ' ')}</td>
                <td>v{p.current_version?.version_number || 1}</td>
                <td>{p.current_version?.effective_date || '—'}</td>
                <td><StatusBadge status={p.status} /></td>
                <td className="actions-cell">
                  {p.status === 'draft' && (
                    <button type="button" className="btn btn-primary btn-sm" onClick={() => publish(p.id)}>Publish</button>
                  )}
                  {p.status !== 'archived' && (
                    <button type="button" className="btn btn-secondary btn-sm" onClick={() => setConfirmArchive(p)}>Archive</button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={open} title="Create Draft Policy" onClose={() => setOpen(false)}>
        <form onSubmit={create} className="form-grid">
          <div className="field">
            <label htmlFor="pol-title">Policy Title</label>
            <input id="pol-title" value={form.title} onChange={(e) => setForm({ ...form, title: e.target.value })} required />
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="pol-cat">Category</label>
              <select id="pol-cat" value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value })}>
                <option value="property_rules">Property Rules</option>
                <option value="visitor_rules">Visitor Rules</option>
                <option value="maintenance_rules">Maintenance Rules</option>
                <option value="parking_rules">Parking Rules</option>
                <option value="waste_management">Waste Management</option>
              </select>
            </div>
            <div className="field">
              <label htmlFor="pol-date">Effective Date</label>
              <input id="pol-date" type="date" value={form.effective_date} onChange={(e) => setForm({ ...form, effective_date: e.target.value })} required />
            </div>
          </div>
          <div className="field">
            <label htmlFor="pol-body">Policy Content</label>
            <textarea id="pol-body" rows={5} value={form.body} onChange={(e) => setForm({ ...form, body: e.target.value })} required />
          </div>
          <label><input type="checkbox" checked={form.requires_acknowledgement} onChange={(e) => setForm({ ...form, requires_acknowledgement: e.target.checked })} /> Require resident acknowledgement</label>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setOpen(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Save Draft</button>
          </div>
        </form>
      </Modal>

      <ConfirmDialog
        open={Boolean(confirmArchive)}
        title="Archive Policy"
        message={`Archive "${confirmArchive?.title}"? Historical versions and acknowledgements remain preserved.`}
        confirmLabel="Archive"
        onConfirm={archive}
        onCancel={() => setConfirmArchive(null)}
      />
    </div>
  )
})
