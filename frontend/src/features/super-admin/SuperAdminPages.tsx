import React, { useEffect, useState } from 'react'
import { adminApi } from '../../api/endpoints'
import { ApiError } from '../../api/client'
import type { AuditLogEntry, Property, User } from '../../api/types'
import { useStores } from '../../app/providers/StoreProvider'
import {
  ErrorAlert,
  LoadingSpinner,
  Modal,
  PageHeader,
  StatCard,
  StatusBadge,
} from '../../components/common/UiPrimitives'

export const AdminOverviewPage: React.FC = () => {
  const [data, setData] = useState<Awaited<ReturnType<typeof adminApi.getDashboard>> | null>(null)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    adminApi
      .getDashboard()
      .then(setData)
      .catch((e) => setError(e instanceof ApiError ? e.message : 'Failed to load dashboard.'))
  }, [])

  if (error) return <ErrorAlert message={error} />
  if (!data) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Platform Overview" subtitle="Global RentEase administration & audit summary" />
      <div className="stats-grid">
        <StatCard label="Total Properties" value={data.total_properties} tone="accent" />
        <StatCard label="Active Properties" value={data.active_properties} />
        <StatCard label="Property Admins" value={data.total_property_admins} />
        <StatCard label="Resident Accounts" value={data.total_resident_accounts} />
        <StatCard label="Active Occupancies" value={data.active_occupancies} />
        <StatCard label="Suspended Accounts" value={data.suspended_accounts} tone={data.suspended_accounts > 0 ? 'warn' : 'default'} />
      </div>

      <div className="card">
        <h2 className="card-title">Recent Platform Activity</h2>
        <div className="table-wrap">
          <table>
            <thead>
              <tr>
                <th>Time</th>
                <th>Action</th>
                <th>Actor Role</th>
                <th>Resource</th>
              </tr>
            </thead>
            <tbody>
              {data.recent_activity.map((log) => (
                <tr key={log.id}>
                  <td>{new Date(log.created_at).toLocaleString()}</td>
                  <td><code>{log.action}</code></td>
                  <td>{log.actor_role || 'system'}</td>
                  <td>{log.resource_type} #{log.resource_id}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  )
}

export const AdminPropertiesPage: React.FC = () => {
  const { uiStore } = useStores()
  const [properties, setProperties] = useState<Property[]>([])
  const [admins, setAdmins] = useState<User[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [createOpen, setCreateOpen] = useState(false)
  const [assignTarget, setAssignTarget] = useState<Property | null>(null)
  const [selectedAdminId, setSelectedAdminId] = useState<string>('')
  const [form, setForm] = useState({ name: '', code: '', property_type: 'apartment_complex', city: '', state: '' })

  const load = async () => {
    setLoading(true)
    try {
      const [props, adm] = await Promise.all([adminApi.getProperties(), adminApi.getPropertyAdmins()])
      setProperties(props)
      setAdmins(adm)
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load properties.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [])

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      await adminApi.createProperty(form)
      uiStore.notify('Property created.', 'success')
      setCreateOpen(false)
      setForm({ name: '', code: '', property_type: 'apartment_complex', city: '', state: '' })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create property.')
    }
  }

  const handleAssign = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!assignTarget || !selectedAdminId) return
    try {
      await adminApi.assignAdmin(assignTarget.id, Number(selectedAdminId))
      uiStore.notify('Property admin assigned.', 'success')
      setAssignTarget(null)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to assign admin.')
    }
  }

  const handleRemoveAdmin = async (propertyId: number, userId: number) => {
    try {
      await adminApi.removeAdmin(propertyId, userId)
      uiStore.notify('Property admin assignment removed.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to remove admin.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Properties"
        subtitle="Create properties and manage Property Admin assignments"
        actions={
          <button type="button" className="btn btn-primary" onClick={() => setCreateOpen(true)}>
            + New Property
          </button>
        }
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Property</th>
              <th>Code</th>
              <th>Type</th>
              <th>Location</th>
              <th>Assigned Admins</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {properties.map((p) => (
              <tr key={p.id}>
                <td><strong>{p.name}</strong></td>
                <td><code>{p.code}</code></td>
                <td>{p.property_type?.replace(/_/g, ' ')}</td>
                <td>{[p.city, p.state].filter(Boolean).join(', ') || '—'}</td>
                <td>
                  {(p.admins || []).map((a) => (
                    <span key={a.id} style={{ display: 'inline-flex', alignItems: 'center', gap: 4, marginRight: 8 }}>
                      <span className="badge badge-indigo">{a.full_name}</span>
                      <button
                        type="button"
                        className="btn btn-ghost btn-sm"
                        onClick={() => handleRemoveAdmin(p.id, a.id)}
                        title="Revoke assignment"
                      >
                        ×
                      </button>
                    </span>
                  ))}
                </td>
                <td><StatusBadge status={p.status || 'active'} /></td>
                <td>
                  <button
                    type="button"
                    className="btn btn-secondary btn-sm"
                    onClick={() => {
                      setAssignTarget(p)
                      setSelectedAdminId(admins[0]?.id ? String(admins[0].id) : '')
                    }}
                  >
                    Assign Admin
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={createOpen} title="Create Property" onClose={() => setCreateOpen(false)}>
        <form onSubmit={handleCreate} className="form-grid">
          <div className="field">
            <label htmlFor="prop-name">Property Name</label>
            <input id="prop-name" value={form.name} onChange={(e) => setForm({ ...form, name: e.target.value })} required />
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="prop-code">Property Code</label>
              <input id="prop-code" value={form.code} onChange={(e) => setForm({ ...form, code: e.target.value })} required />
            </div>
            <div className="field">
              <label htmlFor="prop-type">Property Type</label>
              <select id="prop-type" value={form.property_type} onChange={(e) => setForm({ ...form, property_type: e.target.value })}>
                <option value="apartment_complex">Apartment Complex</option>
                <option value="independent_houses">Independent Houses</option>
                <option value="mixed">Mixed</option>
                <option value="pg_hostel">PG / Hostel</option>
              </select>
            </div>
          </div>
          <div className="form-row-2">
            <div className="field">
              <label htmlFor="prop-city">City</label>
              <input id="prop-city" value={form.city} onChange={(e) => setForm({ ...form, city: e.target.value })} />
            </div>
            <div className="field">
              <label htmlFor="prop-state">State</label>
              <input id="prop-state" value={form.state} onChange={(e) => setForm({ ...form, state: e.target.value })} />
            </div>
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setCreateOpen(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Create Property</button>
          </div>
        </form>
      </Modal>

      <Modal open={Boolean(assignTarget)} title={`Assign Admin to ${assignTarget?.name}`} onClose={() => setAssignTarget(null)}>
        <form onSubmit={handleAssign} className="form-grid">
          <div className="field">
            <label htmlFor="assign-admin">Property Admin</label>
            <select id="assign-admin" value={selectedAdminId} onChange={(e) => setSelectedAdminId(e.target.value)} required>
              {admins.map((a) => (
                <option key={a.id} value={a.id}>{a.full_name} ({a.email})</option>
              ))}
            </select>
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setAssignTarget(null)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Assign</button>
          </div>
        </form>
      </Modal>
    </div>
  )
}

export const AdminPropertyAdminsPage: React.FC = () => {
  const { uiStore } = useStores()
  const [admins, setAdmins] = useState<Array<User & { managed_properties: Array<{ id: number; name: string; code: string }> }>>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)
  const [open, setOpen] = useState(false)
  const [form, setForm] = useState({ full_name: '', email: '', phone: '', password: '' })
  const [inviteInfo, setInviteInfo] = useState<string | null>(null)

  const load = async () => {
    setLoading(true)
    try {
      setAdmins(await adminApi.getPropertyAdmins())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load property admins.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [])

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault()
    try {
      const created = await adminApi.createPropertyAdmin(form)
      if (created.invitation_token) {
        setInviteInfo(`Invitation token for ${created.email}: ${created.invitation_token}`)
      }
      uiStore.notify('Property Admin created.', 'success')
      setOpen(false)
      setForm({ full_name: '', email: '', phone: '', password: '' })
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to create property admin.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Property Admins"
        subtitle="Manage landlord & administrator accounts"
        actions={<button type="button" className="btn btn-primary" onClick={() => setOpen(true)}>+ New Property Admin</button>}
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      {inviteInfo && <div className="alert alert-info">{inviteInfo}</div>}

      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Name</th>
              <th>Email</th>
              <th>Phone</th>
              <th>Assigned Properties</th>
              <th>Status</th>
            </tr>
          </thead>
          <tbody>
            {admins.map((a) => (
              <tr key={a.id}>
                <td><strong>{a.full_name}</strong></td>
                <td>{a.email}</td>
                <td>{a.phone || '—'}</td>
                <td>{a.managed_properties.map((p) => p.name).join(', ') || 'None'}</td>
                <td><StatusBadge status={a.status} /></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      <Modal open={open} title="Create Property Admin" onClose={() => setOpen(false)}>
        <form onSubmit={handleCreate} className="form-grid">
          <div className="field">
            <label htmlFor="pa-name">Full Name</label>
            <input id="pa-name" value={form.full_name} onChange={(e) => setForm({ ...form, full_name: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="pa-email">Email</label>
            <input id="pa-email" type="email" value={form.email} onChange={(e) => setForm({ ...form, email: e.target.value })} required />
          </div>
          <div className="field">
            <label htmlFor="pa-phone">Phone</label>
            <input id="pa-phone" value={form.phone} onChange={(e) => setForm({ ...form, phone: e.target.value })} />
          </div>
          <div className="field">
            <label htmlFor="pa-pass">Initial Password (leave blank to send invitation token)</label>
            <input id="pa-pass" type="password" value={form.password} onChange={(e) => setForm({ ...form, password: e.target.value })} />
          </div>
          <div className="modal-footer">
            <button type="button" className="btn btn-secondary" onClick={() => setOpen(false)}>Cancel</button>
            <button type="submit" className="btn btn-primary">Create</button>
          </div>
        </form>
      </Modal>
    </div>
  )
}

export const AdminUsersPage: React.FC = () => {
  const { uiStore } = useStores()
  const [users, setUsers] = useState<User[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const load = async () => {
    setLoading(true)
    setError(null)
    try {
      setUsers(await adminApi.getUsers())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load users.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
  }, [])

  const toggleSuspend = async (u: User) => {
    const nextStatus = u.status === 'suspended' ? 'active' : 'suspended'
    try {
      await adminApi.updateUser(u.id, { status: nextStatus })
      uiStore.notify(`User ${nextStatus}.`, 'success')
      await load()
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to update user status.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="User Management" subtitle="Review and suspend or reactivate platform accounts" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Name</th>
              <th>Email</th>
              <th>Role</th>
              <th>Status</th>
              <th>Actions</th>
            </tr>
          </thead>
          <tbody>
            {users.map((u) => (
              <tr key={u.id}>
                <td>{u.full_name}</td>
                <td>{u.email}</td>
                <td>{u.role.replace(/_/g, ' ')}</td>
                <td><StatusBadge status={u.status} /></td>
                <td>
                  {u.role !== 'super_admin' && (
                    <button type="button" className="btn btn-secondary btn-sm" onClick={() => toggleSuspend(u)}>
                      {u.status === 'suspended' ? 'Reactivate' : 'Suspend'}
                    </button>
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  )
}

export const AdminAuditLogsPage: React.FC = () => {
  const [logs, setLogs] = useState<AuditLogEntry[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    adminApi
      .getAuditLogs()
      .then((res) => {
        setLogs(res)
      })
      .catch((e) => setError(e instanceof ApiError ? e.message : 'Failed to load audit logs.'))
      .finally(() => setLoading(false))
  }, [])

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="Audit Logs" subtitle="Immutable append-only trail of sensitive platform operations" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      <div className="card table-wrap">
        <table>
          <thead>
            <tr>
              <th>Timestamp</th>
              <th>Action</th>
              <th>Actor</th>
              <th>Property ID</th>
              <th>Resource</th>
              <th>Metadata</th>
            </tr>
          </thead>
          <tbody>
            {logs.map((l) => (
              <tr key={l.id}>
                <td>{new Date(l.created_at).toLocaleString()}</td>
                <td><code>{l.action}</code></td>
                <td>{l.actor_role || 'system'} (#{l.actor_id ?? '—'})</td>
                <td>{l.property_id ?? '—'}</td>
                <td>{l.resource_type} #{l.resource_id ?? '—'}</td>
                <td><code>{JSON.stringify(l.metadata)}</code></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  )
}

export const AdminSettingsPage: React.FC = () => {
  const { uiStore } = useStores()
  const [settings, setSettings] = useState<Array<{ id: number; key: string; value: Record<string, unknown> }>>([])
  const [keyInput, setKeyInput] = useState('support_contact')
  const [valueInput, setValueInput] = useState('{"email":"support@rentease.local"}')
  const [error, setError] = useState<string | null>(null)

  const load = async () => {
    try {
      setSettings(await adminApi.getSettings())
    } catch (e) {
      setError(e instanceof ApiError ? e.message : 'Failed to load platform settings.')
    }
  }
  useEffect(() => {
    void load()
  }, [])

  const save = async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)
    let parsed: Record<string, unknown>
    try {
      const raw = JSON.parse(valueInput) as unknown
      if (typeof raw !== 'object' || raw === null || Array.isArray(raw)) {
        setError('JSON Value must be a JSON object.')
        return
      }
      parsed = raw as Record<string, unknown>
    } catch {
      setError('Invalid JSON format in setting value.')
      return
    }
    try {
      await adminApi.upsertSetting(keyInput, parsed)
      uiStore.notify('Setting saved.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to save setting.')
    }
  }

  return (
    <div>
      <PageHeader title="Platform Settings" subtitle="Global RentEase configuration" />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      <div className="grid-2">
        <div className="card">
          <h2 className="card-title">Update Setting</h2>
          <form onSubmit={save} className="form-grid">
            <div className="field">
              <label htmlFor="set-key">Key</label>
              <input id="set-key" value={keyInput} onChange={(e) => setKeyInput(e.target.value)} required />
            </div>
            <div className="field">
              <label htmlFor="set-val">JSON Value</label>
              <textarea id="set-val" rows={4} value={valueInput} onChange={(e) => setValueInput(e.target.value)} required />
            </div>
            <button type="submit" className="btn btn-primary">Save Setting</button>
          </form>
        </div>
        <div className="card">
          <h2 className="card-title">Active Settings</h2>
          {settings.length === 0 ? (
            <p style={{ color: '#64748b' }}>No custom platform settings stored yet.</p>
          ) : (
            <ul>
              {settings.map((s) => (
                <li key={s.id}><strong>{s.key}:</strong> <code>{JSON.stringify(s.value)}</code></li>
              ))}
            </ul>
          )}
        </div>
      </div>
    </div>
  )
}
