import { describe, expect, it, vi, beforeEach } from 'vitest'
import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { MemoryRouter } from 'react-router-dom'
import { RootStore } from '../stores/RootStore'
import { StoreProvider } from '../app/providers/StoreProvider'
import { LoginPage } from '../features/auth/AuthPages'
import { formatPaise } from '../api/endpoints'
import { StatusBadge } from '../components/common/UiPrimitives'
import { AiAssistantPage } from '../features/ai-assistant/SharedPages'

describe('RentEase Frontend Unit & Component Tests', () => {
  beforeEach(() => {
    vi.restoreAllMocks()
  })

  it('formats integer paise accurately as INR without floating-point drift', () => {
    expect(formatPaise(1000000)).toBe('₹10,000.00')
    expect(formatPaise(400050)).toBe('₹4,000.50')
    expect(formatPaise(0)).toBe('₹0.00')
  })

  it('renders readable status badges', () => {
    render(<StatusBadge status="partially_paid" />)
    expect(screen.getByText('partially paid')).toBeInTheDocument()
  })

  it('validates login form inputs and shows field errors', async () => {
    const store = new RootStore()
    render(
      <StoreProvider store={store}>
        <MemoryRouter>
          <LoginPage />
        </MemoryRouter>
      </StoreProvider>,
    )

    const user = userEvent.setup()
    await user.click(screen.getByRole('button', { name: /sign in/i }))

    expect(await screen.findByText(/enter a valid email address/i)).toBeInTheDocument()
    expect(await screen.findByText(/password is required/i)).toBeInTheDocument()
  })

  it('manages property switcher state cleanly in MobX PropertyStore', () => {
    const store = new RootStore()
    store.authStore.user = {
      id: 2,
      email: 'admin@rentease.local',
      full_name: 'Admin',
      role: 'property_admin',
      status: 'active',
      created_at: new Date().toISOString(),
    }
    store.authStore.properties = [
      { id: 10, name: 'Green Residency', code: 'GREEN' },
      { id: 20, name: 'Sunrise Apartments', code: 'SUNRISE' },
    ]

    expect(store.propertyStore.activePropertyId).toBe(10)
    store.propertyStore.selectProperty(20)
    expect(store.propertyStore.activePropertyId).toBe(20)
    expect(store.propertyStore.activePropertyName).toBe('Sunrise Apartments')

    store.uiStore.setUnreadNotificationsCount(4)
    expect(store.uiStore.unreadNotificationsCount).toBe(4)
  })

  it('renders AI privacy disclosure and public FAQs when AI is disabled', async () => {
    vi.spyOn(globalThis, 'fetch').mockImplementation((input) => {
      const url = typeof input === 'string' ? input : input.toString()
      if (url.includes('/ai/status')) {
        return Promise.resolve(
          new Response(
            JSON.stringify({
              data: {
                enabled: false,
                provider: null,
                model: null,
                daily_limit: 30,
                used_today: 0,
                max_input_chars: 8000,
                privacy_notice: 'AI never accesses private resident records.',
              },
            }),
            { status: 200, headers: { 'Content-Type': 'application/json' } },
          ),
        )
      }
      return Promise.resolve(
        new Response(
          JSON.stringify({
            data: [
              {
                id: 1,
                slug: 'what-is-occupancy',
                category: 'Core Concepts',
                title: 'What is an Occupancy?',
                content: 'RentEase tracks households via occupancies.',
              },
            ],
          }),
          { status: 200, headers: { 'Content-Type': 'application/json' } },
        ),
      )
    })

    const store = new RootStore()
    render(
      <StoreProvider store={store}>
        <AiAssistantPage />
      </StoreProvider>,
    )

    await waitFor(() => {
      expect(screen.getByText(/AI never accesses private resident records/i)).toBeInTheDocument()
      expect(screen.getByText(/AI_ENABLED=false/i)).toBeInTheDocument()
      expect(screen.getByText(/What is an Occupancy\?/i)).toBeInTheDocument()
    })
  })
})
