import { Navigate, Route, Routes } from 'react-router'
import { LoginPage } from '../features/auth/LoginPage'
import { RequireAdmin } from '../features/auth/RequireAdmin'
import { MechanicDetailPage } from '../features/mechanics/MechanicDetailPage'
import { MechanicsPage } from '../features/mechanics/MechanicsPage'
import { AdminLayout } from './AdminLayout'

export function AppRoutes() {
  return (
    <Routes>
      <Route path="/login" element={<LoginPage />} />
      <Route
        element={
          <RequireAdmin>
            <AdminLayout />
          </RequireAdmin>
        }
      >
        <Route index element={<MechanicsPage />} />
        <Route path="mechanics/:id" element={<MechanicDetailPage />} />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
