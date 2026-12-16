import React, { useState } from 'react'
import { Link, useNavigate, useSearchParams } from 'react-router-dom'
import { useForm } from 'react-hook-form'
import { z } from 'zod'
import { zodResolver } from '@hookform/resolvers/zod'
import { useStores } from '../../app/providers/StoreProvider'
import { apiRequest, ApiError } from '../../api/client'
import { ErrorAlert } from '../../components/common/UiPrimitives'

const loginSchema = z.object({
  email: z.string().email('Enter a valid email address'),
  password: z.string().min(1, 'Password is required'),
})

type LoginForm = z.infer<typeof loginSchema>

export const LoginPage: React.FC = () => {
  const { authStore } = useStores()
  const navigate = useNavigate()
  const [serverError, setServerError] = useState<string | null>(null)

  const {
    register,
    handleSubmit,
    formState: { errors, isSubmitting },
  } = useForm<LoginForm>({ resolver: zodResolver(loginSchema) })

  const onSubmit = async (values: LoginForm) => {
    setServerError(null)
    try {
      const data = await authStore.login(values.email, values.password)
      if (data.user.role === 'super_admin') navigate('/admin')
      else if (data.user.role === 'property_admin') navigate('/property')
      else navigate('/resident')
    } catch (err) {
      setServerError(err instanceof ApiError ? err.message : 'Unable to sign in.')
    }
  }

  return (
    <div className="auth-shell">
      <div className="auth-card">
        <div className="auth-brand">
          <div className="brand-mark">R</div>
          <strong style={{ fontSize: 20 }}>RentEase</strong>
        </div>
        <h1 className="auth-title">Sign in to your account</h1>
        <p className="auth-subtitle">Household &amp; multi-property management portal</p>

        <ErrorAlert message={serverError} onDismiss={() => setServerError(null)} />

        <form onSubmit={handleSubmit(onSubmit)} className="form-grid" noValidate>
          <div className="field">
            <label htmlFor="login-email">Email</label>
            <input id="login-email" type="email" autoComplete="email" {...register('email')} />
            {errors.email && <span className="field-error">{errors.email.message}</span>}
          </div>

          <div className="field">
            <label htmlFor="login-password">Password</label>
            <input id="login-password" type="password" autoComplete="current-password" {...register('password')} />
            {errors.password && <span className="field-error">{errors.password.message}</span>}
          </div>

          <button type="submit" className="btn btn-primary" disabled={isSubmitting}>
            {isSubmitting ? 'Signing in...' : 'Sign In'}
          </button>
        </form>

        <div style={{ marginTop: 16, display: 'flex', justifyContent: 'space-between', fontSize: 13 }}>
          <Link to="/forgot-password">Forgot password?</Link>
          <Link to="/accept-invitation">Have an invitation token?</Link>
        </div>
      </div>
    </div>
  )
}

export const ForgotPasswordPage: React.FC = () => {
  const [email, setEmail] = useState('')
  const [message, setMessage] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)
    try {
      const res = await apiRequest<{ message: string }>('/auth/password/forgot', {
        method: 'POST',
        body: { email },
      })
      setMessage(res.message)
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Request failed.')
    }
  }

  return (
    <div className="auth-shell">
      <div className="auth-card">
        <h1 className="auth-title">Forgot Password</h1>
        <p className="auth-subtitle">Enter your account email to receive a reset link.</p>
        <ErrorAlert message={error} onDismiss={() => setError(null)} />
        {message && <div className="alert alert-info">{message}</div>}
        <form onSubmit={handleSubmit} className="form-grid">
          <div className="field">
            <label htmlFor="forgot-email">Email</label>
            <input id="forgot-email" type="email" value={email} onChange={(e) => setEmail(e.target.value)} required />
          </div>
          <button type="submit" className="btn btn-primary">Send Reset Link</button>
        </form>
        <p style={{ marginTop: 16, fontSize: 13 }}>
          <Link to="/login">Back to Sign In</Link>
        </p>
      </div>
    </div>
  )
}

export const ResetPasswordPage: React.FC = () => {
  const [params] = useSearchParams()
  const navigate = useNavigate()
  const [token, setToken] = useState(params.get('token') || '')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)
    try {
      await apiRequest('/auth/password/reset', { method: 'POST', body: { token, password } })
      navigate('/login')
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Reset failed.')
    }
  }

  return (
    <div className="auth-shell">
      <div className="auth-card">
        <h1 className="auth-title">Reset Password</h1>
        <ErrorAlert message={error} onDismiss={() => setError(null)} />
        <form onSubmit={handleSubmit} className="form-grid">
          <div className="field">
            <label htmlFor="reset-token">Reset Token</label>
            <input id="reset-token" value={token} onChange={(e) => setToken(e.target.value)} required />
          </div>
          <div className="field">
            <label htmlFor="reset-password">New Password (min 8 characters)</label>
            <input id="reset-password" type="password" value={password} onChange={(e) => setPassword(e.target.value)} minLength={8} required />
          </div>
          <button type="submit" className="btn btn-primary">Reset Password</button>
        </form>
      </div>
    </div>
  )
}

export const AcceptInvitationPage: React.FC = () => {
  const [params] = useSearchParams()
  const navigate = useNavigate()
  const { authStore } = useStores()
  const [token, setToken] = useState(params.get('token') || '')
  const [fullName, setFullName] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault()
    setError(null)
    try {
      await authStore.acceptInvitation(token, password, fullName || undefined)
      const role = authStore.user?.role
      if (role === 'property_admin') navigate('/property')
      else if (role === 'primary_resident') navigate('/resident')
      else navigate('/')
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Activation failed.')
    }
  }

  return (
    <div className="auth-shell">
      <div className="auth-card">
        <h1 className="auth-title">Activate Your Account</h1>
        <p className="auth-subtitle">Enter your invitation token and set your password.</p>
        <ErrorAlert message={error} onDismiss={() => setError(null)} />
        <form onSubmit={handleSubmit} className="form-grid">
          <div className="field">
            <label htmlFor="inv-token">Invitation Token</label>
            <input id="inv-token" value={token} onChange={(e) => setToken(e.target.value)} required />
          </div>
          <div className="field">
            <label htmlFor="inv-name">Full Name (optional)</label>
            <input id="inv-name" value={fullName} onChange={(e) => setFullName(e.target.value)} />
          </div>
          <div className="field">
            <label htmlFor="inv-password">Password (min 8 characters)</label>
            <input id="inv-password" type="password" value={password} onChange={(e) => setPassword(e.target.value)} minLength={8} required />
          </div>
          <button type="submit" className="btn btn-primary">Activate Account</button>
        </form>
        <p style={{ marginTop: 16, fontSize: 13 }}>
          <Link to="/login">Back to Sign In</Link>
        </p>
      </div>
    </div>
  )
}
