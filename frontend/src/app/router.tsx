import React from 'react'
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'
import { observer } from 'mobx-react-lite'
import { useStores } from './providers/StoreProvider'
import { AppShell } from '../layouts/AppShell'
import { LoadingSpinner } from '../components/common/UiPrimitives'
import {
  AcceptInvitationPage,
  ForgotPasswordPage,
  LoginPage,
  ResetPasswordPage,
} from '../features/auth/AuthPages'
import {
  AdminAuditLogsPage,
  AdminOverviewPage,
  AdminPropertiesPage,
  AdminPropertyAdminsPage,
  AdminSettingsPage,
  AdminUsersPage,
} from '../features/super-admin/SuperAdminPages'
import {
  BuildingsUnitsPage,
  DocumentRequirementsPage,
  DocumentReviewsPage,
  OccupanciesPage,
  PoliciesPage,
  PropertyDashboardPage,
} from '../features/properties/PropertyAdminPages'
import {
  BillingPage,
  PaymentSettingsPage,
  PaymentVerificationPage,
  ReportsPage,
} from '../features/billing/PropertyBillingPaymentPages'
import {
  MyHouseholdPage,
  ResidentBillingPage,
  ResidentDashboardPage,
  ResidentDocumentsPage,
  ResidentPoliciesPage,
} from '../features/resident/ResidentPages'
import { AiAssistantPage, NotificationsPage } from '../features/ai-assistant/SharedPages'
import type { UserRole } from '../api/types'

const HomeRedirect: React.FC = observer(() => {
  const { authStore } = useStores()
  if (authStore.loading) return <LoadingSpinner label="Loading RentEase..." />
  if (!authStore.user) return <Navigate to="/login" replace />
  if (authStore.user.role === 'super_admin') return <Navigate to="/admin" replace />
  if (authStore.user.role === 'property_admin') return <Navigate to="/property" replace />
  return <Navigate to="/resident" replace />
})

const RequireRole: React.FC<{ roles: UserRole[]; children: React.ReactNode }> = observer(({ roles, children }) => {
  const { authStore } = useStores()
  if (authStore.loading) return <LoadingSpinner label="Checking session..." />
  if (!authStore.user) return <Navigate to="/login" replace />
  if (!roles.includes(authStore.user.role)) return <Navigate to="/" replace />
  return <>{children}</>
})

export const AppRouter: React.FC = () => (
  <BrowserRouter>
    <Routes>
      <Route path="/" element={<HomeRedirect />} />
      <Route path="/login" element={<LoginPage />} />
      <Route path="/forgot-password" element={<ForgotPasswordPage />} />
      <Route path="/reset-password" element={<ResetPasswordPage />} />
      <Route path="/accept-invitation" element={<AcceptInvitationPage />} />

      <Route element={<AppShell />}>
        <Route
          path="/admin"
          element={
            <RequireRole roles={['super_admin']}>
              <AdminOverviewPage />
            </RequireRole>
          }
        />
        <Route
          path="/admin/properties"
          element={
            <RequireRole roles={['super_admin']}>
              <AdminPropertiesPage />
            </RequireRole>
          }
        />
        <Route
          path="/admin/property-admins"
          element={
            <RequireRole roles={['super_admin']}>
              <AdminPropertyAdminsPage />
            </RequireRole>
          }
        />
        <Route
          path="/admin/users"
          element={
            <RequireRole roles={['super_admin']}>
              <AdminUsersPage />
            </RequireRole>
          }
        />
        <Route
          path="/admin/audit-logs"
          element={
            <RequireRole roles={['super_admin']}>
              <AdminAuditLogsPage />
            </RequireRole>
          }
        />
        <Route
          path="/admin/settings"
          element={
            <RequireRole roles={['super_admin']}>
              <AdminSettingsPage />
            </RequireRole>
          }
        />

        <Route
          path="/property"
          element={
            <RequireRole roles={['property_admin']}>
              <PropertyDashboardPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/units"
          element={
            <RequireRole roles={['property_admin']}>
              <BuildingsUnitsPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/occupancies"
          element={
            <RequireRole roles={['property_admin']}>
              <OccupanciesPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/document-requirements"
          element={
            <RequireRole roles={['property_admin']}>
              <DocumentRequirementsPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/document-reviews"
          element={
            <RequireRole roles={['property_admin']}>
              <DocumentReviewsPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/policies"
          element={
            <RequireRole roles={['property_admin']}>
              <PoliciesPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/billing"
          element={
            <RequireRole roles={['property_admin']}>
              <BillingPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/payment-settings"
          element={
            <RequireRole roles={['property_admin']}>
              <PaymentSettingsPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/payment-verification"
          element={
            <RequireRole roles={['property_admin']}>
              <PaymentVerificationPage />
            </RequireRole>
          }
        />
        <Route
          path="/property/reports"
          element={
            <RequireRole roles={['property_admin']}>
              <ReportsPage />
            </RequireRole>
          }
        />

        <Route
          path="/resident"
          element={
            <RequireRole roles={['primary_resident']}>
              <ResidentDashboardPage />
            </RequireRole>
          }
        />
        <Route
          path="/resident/household"
          element={
            <RequireRole roles={['primary_resident']}>
              <MyHouseholdPage />
            </RequireRole>
          }
        />
        <Route
          path="/resident/documents"
          element={
            <RequireRole roles={['primary_resident']}>
              <ResidentDocumentsPage />
            </RequireRole>
          }
        />
        <Route
          path="/resident/policies"
          element={
            <RequireRole roles={['primary_resident']}>
              <ResidentPoliciesPage />
            </RequireRole>
          }
        />
        <Route
          path="/resident/billing"
          element={
            <RequireRole roles={['primary_resident']}>
              <ResidentBillingPage />
            </RequireRole>
          }
        />

        <Route
          path="/notifications"
          element={
            <RequireRole roles={['super_admin', 'property_admin', 'primary_resident']}>
              <NotificationsPage />
            </RequireRole>
          }
        />
        <Route
          path="/ai-helper"
          element={
            <RequireRole roles={['super_admin', 'property_admin', 'primary_resident']}>
              <AiAssistantPage />
            </RequireRole>
          }
        />
      </Route>

      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  </BrowserRouter>
)
