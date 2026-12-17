import type { ReactNode } from 'react'
import { Navigate, Route, Routes } from 'react-router'
import { isOwner } from '../domain/roles'
import { useAuth } from '../features/auth/authContext'
import { AssistantUsagePage } from '../features/assistant/AssistantUsagePage'
import { LoginPage } from '../features/auth/LoginPage'
import { RequireAdmin } from '../features/auth/RequireAdmin'
import { ComplaintsIndexPage } from '../features/complaints/ComplaintsIndexPage'
import { ComplaintsPage } from '../features/complaints/ComplaintsPage'
import { AddMechanicPage } from '../features/mechanics/AddMechanicPage'
import { MechanicDetailPage } from '../features/mechanics/MechanicDetailPage'
import { MechanicsPage } from '../features/mechanics/MechanicsPage'
import { OverviewPage } from '../features/overview/OverviewPage'
import { SetPasswordPage } from '../features/staff/SetPasswordPage'
import { StaffPage } from '../features/staff/StaffPage'
import { UsagePage } from '../features/usage/UsagePage'
import { UsersPage } from '../features/users/UsersPage'
import { AdminLayout } from './AdminLayout'

/** Owner-only pages send everyone else back to the Overview (#226). The API checks too. */
function OwnerOnly({ children }: { children: ReactNode }) {
  const { session } = useAuth()
  return isOwner(session?.user) ? children : <Navigate to="/" replace />
}

export function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route path="/set-password" element={<SetPasswordPage />} />
      <Route
        element={
          <RequireAdmin>
            <AdminLayout />
          </RequireAdmin>
        }
      >
        <Route index element={<OverviewPage />} />
        <Route path="listings" element={<MechanicsPage />} />
        <Route path="mechanics/new" element={<AddMechanicPage />} />
        <Route path="mechanics/:id" element={<MechanicDetailPage />} />
        <Route path="mechanics/:id/complaints" element={<ComplaintsPage />} />
        <Route path="complaints" element={<ComplaintsIndexPage />} />
        <Route path="usage" element={<UsagePage />} />
        <Route
          path="users"
          element={
            <OwnerOnly>
              <UsersPage />
            </OwnerOnly>
          }
        />
        <Route
          path="staff"
          element={
            <OwnerOnly>
              <StaffPage />
            </OwnerOnly>
          }
        />
        <Route path="assistant" element={<AssistantUsagePage />} />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
