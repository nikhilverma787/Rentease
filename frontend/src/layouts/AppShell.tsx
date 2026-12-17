import React, { useEffect } from 'react'
import { NavLink, Outlet, useNavigate } from 'react-router-dom'
import { observer } from 'mobx-react-lite'
import {
  Bell,
  Bot,
  Building2,
  ClipboardList,
  CreditCard,
  FileCheck2,
  FileText,
  Home,
  LayoutDashboard,
  LogOut,
  Menu,
  Receipt,
  Settings,
  ShieldCheck,
  Users,
} from 'lucide-react'
import { useStores } from '../app/providers/StoreProvider'
import { notificationsApi } from '../api/endpoints'
import { ToastIcon } from '../components/common/UiPrimitives'

interface NavItemConfig {
  to: string
  label: string
  icon: React.ReactNode
}

export const AppShell: React.FC = observer(() => {
  const { authStore, propertyStore, uiStore } = useStores()
  const navigate = useNavigate()
  const user = authStore.user

  useEffect(() => {
    let active = true
    notificationsApi
      .getNotifications()
      .then((res) => {
        if (active) uiStore.setUnreadNotificationsCount(res.unread_count)
      })
      .catch(() => {})
    return () => {
      active = false
    }
  }, [authStore.user?.id, uiStore])

  if (!user) return null

  const navItems: NavItemConfig[] = (() => {
    if (user.role === 'super_admin') {
      return [
        { to: '/admin', label: 'Overview', icon: <LayoutDashboard size={17} /> },
        { to: '/admin/properties', label: 'Properties', icon: <Building2 size={17} /> },
        { to: '/admin/property-admins', label: 'Property Admins', icon: <Users size={17} /> },
        { to: '/admin/users', label: 'User Management', icon: <ShieldCheck size={17} /> },
        { to: '/admin/audit-logs', label: 'Audit Logs', icon: <ClipboardList size={17} /> },
        { to: '/admin/settings', label: 'Platform Settings', icon: <Settings size={17} /> },
        { to: '/ai-helper', label: 'AI Helper', icon: <Bot size={17} /> },
      ]
    }

    if (user.role === 'property_admin') {
      return [
        { to: '/property', label: 'Dashboard', icon: <LayoutDashboard size={17} /> },
        { to: '/property/units', label: 'Buildings & Units', icon: <Building2 size={17} /> },
        { to: '/property/occupancies', label: 'Households & Occupancies', icon: <Home size={17} /> },
        { to: '/property/document-requirements', label: 'Doc Requirements', icon: <FileText size={17} /> },
        { to: '/property/document-reviews', label: 'Document Review', icon: <FileCheck2 size={17} /> },
        { to: '/property/policies', label: 'Policies', icon: <ShieldCheck size={17} /> },
        { to: '/property/billing', label: 'Bills', icon: <Receipt size={17} /> },
        { to: '/property/payment-settings', label: 'Payment Settings', icon: <Settings size={17} /> },
        { to: '/property/payment-verification', label: 'Payment Verification', icon: <CreditCard size={17} /> },
        { to: '/property/reports', label: 'Reports', icon: <ClipboardList size={17} /> },
        { to: '/notifications', label: 'Notifications', icon: <Bell size={17} /> },
        { to: '/ai-helper', label: 'AI Helper', icon: <Bot size={17} /> },
      ]
    }

    return [
      { to: '/resident', label: 'Dashboard', icon: <LayoutDashboard size={17} /> },
      { to: '/resident/household', label: 'My Household', icon: <Home size={17} /> },
      { to: '/resident/documents', label: 'My Documents', icon: <FileCheck2 size={17} /> },
      { to: '/resident/policies', label: 'Policies', icon: <ShieldCheck size={17} /> },
      { to: '/resident/billing', label: 'Bills & Payments', icon: <Receipt size={17} /> },
      { to: '/notifications', label: 'Notifications', icon: <Bell size={17} /> },
      { to: '/ai-helper', label: 'AI Helper', icon: <Bot size={17} /> },
    ]
  })()

  const handleLogout = async () => {
    await authStore.logout()
    navigate('/login')
  }

  return (
    <div className="app-layout">
      <aside className={`sidebar ${uiStore.sidebarOpen ? 'open' : ''}`}>
        <div className="sidebar-brand">
          <div className="brand-mark">R</div>
          <span>RentEase</span>
        </div>
        <div className="sidebar-role">{user.role.replace(/_/g, ' ')}</div>
        <nav className="nav-list" aria-label="Primary navigation">
          {navItems.map((item) => (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.to === '/admin' || item.to === '/property' || item.to === '/resident'}
              className={({ isActive }) => `nav-item ${isActive ? 'active' : ''}`}
              onClick={() => uiStore.closeSidebar()}
            >
              {item.icon}
              <span>{item.label}</span>
            </NavLink>
          ))}
        </nav>
        <button type="button" className="nav-item btn-ghost" onClick={handleLogout}>
          <LogOut size={17} />
          <span>Sign Out</span>
        </button>
      </aside>

      <div className="main-area">
        <header className="topbar">
          <div className="topbar-left">
            <button
              type="button"
              className="icon-btn mobile-menu-btn"
              onClick={() => uiStore.toggleSidebar()}
              aria-label="Toggle menu"
            >
              <Menu size={20} />
            </button>

            {user.role === 'property_admin' && authStore.properties.length > 0 && (
              <div className="field" style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
                <label htmlFor="property-switcher" style={{ fontSize: 12, color: '#475569' }}>
                  Property
                </label>
                <select
                  id="property-switcher"
                  className="property-select"
                  value={propertyStore.activePropertyId ?? ''}
                  onChange={(e) => propertyStore.selectProperty(Number(e.target.value))}
                >
                  {authStore.properties.map((p) => (
                    <option key={p.id} value={p.id}>
                      {p.name} ({p.code})
                    </option>
                  ))}
                </select>
              </div>
            )}

            {user.role === 'primary_resident' && authStore.properties.length > 0 && (
              <div className="field" style={{ flexDirection: 'row', alignItems: 'center', gap: 8 }}>
                <label htmlFor="occupancy-switcher" style={{ fontSize: 12, color: '#475569' }}>
                  Occupancy
                </label>
                <select
                  id="occupancy-switcher"
                  className="property-select"
                  value={propertyStore.activeOccupancyId ?? ''}
                  onChange={(e) => propertyStore.selectOccupancy(Number(e.target.value))}
                >
                  {authStore.properties.map((p) => (
                    <option key={p.occupancy_id} value={p.occupancy_id}>
                      {p.name} — Unit {p.unit_number} ({p.occupancy_status})
                    </option>
                  ))}
                </select>
              </div>
            )}
          </div>

          <div className="topbar-right">
            <button
              type="button"
              className="btn btn-secondary btn-sm"
              onClick={() => navigate('/notifications')}
              aria-label="Notifications"
            >
              <Bell size={15} />
              <span>{uiStore.unreadNotificationsCount > 0 ? `${uiStore.unreadNotificationsCount} unread` : 'Notifications'}</span>
            </button>
            <div style={{ textAlign: 'right' }}>
              <div style={{ fontSize: 13, fontWeight: 600 }}>{user.full_name}</div>
              <div style={{ fontSize: 11, color: '#64748b' }}>{user.email}</div>
            </div>
          </div>
        </header>

        <main className="content-container">
          <Outlet />
        </main>
      </div>

      <div className="toast-stack" aria-live="polite">
        {uiStore.toasts.map((toast) => (
          <div key={toast.id} className={`toast toast-${toast.type}`}>
            <ToastIcon type={toast.type} />
            <span>{toast.message}</span>
          </div>
        ))}
      </div>
    </div>
  )
})
