import React from 'react'
import { AlertCircle, CheckCircle2, Info, Loader2, X } from 'lucide-react'
import { formatPaise } from '../../api/endpoints'

const BADGE_CLASSES: Record<string, string> = {
  active: 'badge-green',
  approved: 'badge-green',
  verified: 'badge-green',
  paid: 'badge-green',
  published: 'badge-green',
  available: 'badge-blue',
  issued: 'badge-blue',
  submitted: 'badge-amber',
  under_review: 'badge-amber',
  partially_paid: 'badge-amber',
  pending: 'badge-amber',
  pending_activation: 'badge-amber',
  draft: 'badge-slate',
  inactive: 'badge-slate',
  archived: 'badge-slate',
  closed: 'badge-slate',
  waived: 'badge-slate',
  occupied: 'badge-indigo',
  rejected: 'badge-red',
  resubmission_required: 'badge-red',
  overdue: 'badge-red',
  suspended: 'badge-red',
  deactivated: 'badge-red',
  void: 'badge-red',
}

export const StatusBadge: React.FC<{ status: string }> = ({ status }) => {
  const cls = BADGE_CLASSES[status] || 'badge-slate'
  return <span className={`badge ${cls}`}>{status.replace(/_/g, ' ')}</span>
}

export const CurrencyDisplay: React.FC<{ paise: number }> = ({ paise }) => (
  <span className="font-mono">{formatPaise(paise)}</span>
)

export const StatCard: React.FC<{
  label: string
  value: React.ReactNode
  hint?: React.ReactNode
  tone?: 'default' | 'accent' | 'warn' | 'danger'
}> = ({ label, value, hint, tone = 'default' }) => (
  <div className={`stat-card stat-card-${tone}`}>
    <div className="stat-label">{label}</div>
    <div className="stat-value">{value}</div>
    {hint && <div className="stat-hint">{hint}</div>}
  </div>
)

export const PageHeader: React.FC<{
  title: string
  subtitle?: string
  actions?: React.ReactNode
}> = ({ title, subtitle, actions }) => (
  <div className="page-header">
    <div>
      <h1 className="page-title">{title}</h1>
      {subtitle && <p className="page-subtitle">{subtitle}</p>}
    </div>
    {actions && <div className="page-actions">{actions}</div>}
  </div>
)

export const LoadingSpinner: React.FC<{ label?: string }> = ({ label = 'Loading...' }) => (
  <div className="loading-state" role="status">
    <Loader2 className="spin" size={20} />
    <span>{label}</span>
  </div>
)

export const EmptyState: React.FC<{
  title: string
  description: string
  action?: React.ReactNode
}> = ({ title, description, action }) => (
  <div className="empty-state">
    <Info size={28} className="empty-icon" />
    <h3>{title}</h3>
    <p>{description}</p>
    {action}
  </div>
)

export const ErrorAlert: React.FC<{ message: string | null; onDismiss?: () => void }> = ({
  message,
  onDismiss,
}) => {
  if (!message) return null
  return (
    <div className="alert alert-error" role="alert">
      <AlertCircle size={18} />
      <span>{message}</span>
      {onDismiss && (
        <button type="button" className="icon-btn" onClick={onDismiss} aria-label="Dismiss error">
          <X size={16} />
        </button>
      )}
    </div>
  )
}

export const Modal: React.FC<{
  open: boolean
  title: string
  onClose: () => void
  children: React.ReactNode
}> = ({ open, title, onClose, children }) => {
  if (!open) return null
  return (
    <div className="modal-backdrop" role="dialog" aria-modal="true" aria-label={title}>
      <div className="modal-panel">
        <div className="modal-header">
          <h2>{title}</h2>
          <button type="button" className="icon-btn" onClick={onClose} aria-label="Close modal">
            <X size={18} />
          </button>
        </div>
        <div className="modal-body">{children}</div>
      </div>
    </div>
  )
}

export const ConfirmDialog: React.FC<{
  open: boolean
  title: string
  message: string
  confirmLabel?: string
  danger?: boolean
  onConfirm: () => void
  onCancel: () => void
}> = ({ open, title, message, confirmLabel = 'Confirm', danger = false, onConfirm, onCancel }) => (
  <Modal open={open} title={title} onClose={onCancel}>
    <p className="confirm-message">{message}</p>
    <div className="modal-footer">
      <button type="button" className="btn btn-secondary" onClick={onCancel}>
        Cancel
      </button>
      <button
        type="button"
        className={`btn ${danger ? 'btn-danger' : 'btn-primary'}`}
        onClick={onConfirm}
      >
        {confirmLabel}
      </button>
    </div>
  </Modal>
)

export const ToastIcon: React.FC<{ type: 'success' | 'error' | 'info' }> = ({ type }) => {
  if (type === 'success') return <CheckCircle2 size={16} />
  if (type === 'error') return <AlertCircle size={16} />
  return <Info size={16} />
}
