import React, { useEffect, useState } from 'react'
import { aiApi, notificationsApi } from '../../api/endpoints'
import { ApiError } from '../../api/client'
import type { NotificationItem } from '../../api/types'
import { useStores } from '../../app/providers/StoreProvider'
import { ErrorAlert, LoadingSpinner, PageHeader, StatusBadge } from '../../components/common/UiPrimitives'

export const NotificationsPage: React.FC = () => {
  const { uiStore } = useStores()
  const [items, setItems] = useState<NotificationItem[]>([])
  const [loading, setLoading] = useState(true)
  const [error, setError] = useState<string | null>(null)

  const load = async () => {
    setLoading(true)
    setError(null)
    try {
      const res = await notificationsApi.getNotifications()
      setItems(res.items)
      uiStore.setUnreadNotificationsCount(res.unread_count)
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to load notifications.')
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    void load()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  const markRead = async (id: number) => {
    try {
      await notificationsApi.markRead(id)
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to mark notification read.')
    }
  }

  const markAll = async () => {
    try {
      await notificationsApi.markAllRead()
      uiStore.notify('All notifications marked read.', 'success')
      await load()
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Failed to mark notifications read.')
    }
  }

  if (loading) return <LoadingSpinner />

  return (
    <div>
      <PageHeader
        title="Notifications"
        subtitle="In-app updates and alerts"
        actions={<button type="button" className="btn btn-secondary" onClick={markAll}>Mark All Read</button>}
      />
      <ErrorAlert message={error} onDismiss={() => setError(null)} />
      <div className="form-grid">
        {items.length === 0 ? (
          <div className="card">No notifications yet.</div>
        ) : (
          items.map((n) => (
            <div key={n.id} className="card" style={{ borderLeft: n.read_at ? undefined : '4px solid #3730a3' }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 6 }}>
                <strong>{n.title}</strong>
                <div style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
                  <StatusBadge status={n.read_at ? 'closed' : 'active'} />
                  {!n.read_at && (
                    <button type="button" className="btn btn-secondary btn-sm" onClick={() => markRead(n.id)}>
                      Mark Read
                    </button>
                  )}
                </div>
              </div>
              <p style={{ margin: '0 0 6px' }}>{n.body}</p>
              <div style={{ fontSize: 12, color: '#64748b' }}>{new Date(n.created_at).toLocaleString()}</div>
            </div>
          ))
        )}
      </div>
    </div>
  )
}

export const AiAssistantPage: React.FC = () => {
  const [status, setStatus] = useState<Awaited<ReturnType<typeof aiApi.getStatus>> | null>(null)
  const [faqs, setFaqs] = useState<Awaited<ReturnType<typeof aiApi.getFaqs>>>([])
  const [message, setMessage] = useState('')
  const [messages, setMessages] = useState<Array<{ role: 'user' | 'assistant'; text: string }>>([])
  const [sending, setSending] = useState(false)
  const [error, setError] = useState<string | null>(null)

  useEffect(() => {
    Promise.all([aiApi.getStatus(), aiApi.getFaqs()])
      .then(([st, f]) => {
        setStatus(st)
        setFaqs(f)
      })
      .catch((e) => setError(e instanceof ApiError ? e.message : 'Failed to load AI helper status.'))
  }, [])

  const send = async (e: React.FormEvent) => {
    e.preventDefault()
    if (!message.trim()) return
    const prompt = message.trim()
    setMessages((prev) => [...prev, { role: 'user', text: prompt }])
    setMessage('')
    setSending(true)
    setError(null)
    try {
      const res = await aiApi.chat(prompt)
      setMessages((prev) => [...prev, { role: 'assistant', text: res.reply }])
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'AI helper unavailable.')
    } finally {
      setSending(false)
    }
  }

  if (!status) return <LoadingSpinner />

  return (
    <div>
      <PageHeader title="RentEase Helper" subtitle="Optional isolated assistant & public knowledge base" />
      <div className="alert alert-info">{status.privacy_notice}</div>
      <ErrorAlert message={error} onDismiss={() => setError(null)} />

      <div className="grid-2">
        <div className="card">
          <h2 className="card-title">
            Assistant {status.enabled ? `(${status.provider} · ${status.model})` : '(Disabled)'}
          </h2>
          {!status.enabled ? (
            <p style={{ color: '#64748b' }}>
              AI Assistant is currently disabled (<code>AI_ENABLED=false</code>). All core RentEase features continue operating normally.
            </p>
          ) : (
            <>
              <div style={{ minHeight: 180, maxHeight: 340, overflowY: 'auto', display: 'grid', gap: 10, marginBottom: 14 }}>
                {messages.map((m, idx) => (
                  <div
                    key={idx}
                    style={{
                      padding: 10,
                      borderRadius: 8,
                      background: m.role === 'user' ? '#eef2ff' : '#f8fafc',
                      border: '1px solid #e2e8f0',
                    }}
                  >
                    <strong style={{ fontSize: 12 }}>{m.role === 'user' ? 'You' : 'Helper'}</strong>
                    <div style={{ whiteSpace: 'pre-wrap' }}>{m.text}</div>
                  </div>
                ))}
              </div>
              <form onSubmit={send} style={{ display: 'flex', gap: 8 }}>
                <input
                  className="search-input"
                  style={{ flex: 1 }}
                  placeholder="Ask a general RentEase question or calculation..."
                  value={message}
                  onChange={(e) => setMessage(e.target.value)}
                  disabled={sending}
                />
                <button type="submit" className="btn btn-primary" disabled={sending}>
                  {sending ? 'Sending...' : 'Ask'}
                </button>
              </form>
            </>
          )}
        </div>

        <div className="card">
          <h2 className="card-title">Public RentEase FAQs</h2>
          <div style={{ display: 'grid', gap: 12 }}>
            {faqs.map((f) => (
              <div key={f.id} style={{ borderBottom: '1px solid #e2e8f0', paddingBottom: 10 }}>
                <div style={{ fontSize: 11, textTransform: 'uppercase', color: '#475569' }}>{f.category}</div>
                <strong>{f.title}</strong>
                <p style={{ margin: '4px 0 0', fontSize: 14, color: '#334155' }}>{f.content}</p>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  )
}
