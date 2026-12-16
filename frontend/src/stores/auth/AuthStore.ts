import { makeAutoObservable, runInAction } from 'mobx'
import { apiRequest } from '../../api/client'
import type { PropertySummary, User } from '../../api/types'

interface AuthResponse {
  user: User
  csrf_token: string
  properties: PropertySummary[]
}

export class AuthStore {
  user: User | null = null
  csrfToken: string | null = null
  properties: PropertySummary[] = []
  loading = true
  error: string | null = null

  constructor() {
    makeAutoObservable(this)
  }

  get isAuthenticated(): boolean {
    return this.user !== null
  }

  setCsrfToken(token: string) {
    this.csrfToken = token
  }

  async bootstrap() {
    this.loading = true
    try {
      const data = await apiRequest<AuthResponse>('/auth/me')
      runInAction(() => {
        this.user = data.user
        this.csrfToken = data.csrf_token
        this.properties = data.properties || []
        this.loading = false
      })
    } catch {
      runInAction(() => {
        this.user = null
        this.properties = []
        this.loading = false
      })
    }
  }

  async login(email: string, password: string) {
    this.error = null
    const data = await apiRequest<AuthResponse>('/auth/login', {
      method: 'POST',
      body: { email, password },
    })
    runInAction(() => {
      this.user = data.user
      this.csrfToken = data.csrf_token
      this.properties = data.properties || []
    })
    return data
  }

  async acceptInvitation(token: string, password: string, fullName?: string) {
    const data = await apiRequest<{ user: User; csrf_token: string }>('/invitations/accept', {
      method: 'POST',
      body: { token, password, full_name: fullName },
    })
    runInAction(() => {
      this.user = data.user
      this.csrfToken = data.csrf_token
    })
    await this.bootstrap()
  }

  async logout() {
    try {
      await apiRequest('/auth/logout', { method: 'DELETE' })
    } finally {
      runInAction(() => {
        this.user = null
        this.csrfToken = null
        this.properties = []
      })
    }
  }
}
