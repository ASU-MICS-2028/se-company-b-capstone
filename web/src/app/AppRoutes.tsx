import { Navigate, Route, Routes } from 'react-router'
import { AssistantUsagePage } from '../features/assistant/AssistantUsagePage'
import { LoginPage } from '../features/auth/LoginPage'
import { RequireAdmin } from '../features/auth/RequireAdmin'
import { ComplaintsIndexPage } from '../features/complaints/ComplaintsIndexPage'
import { ComplaintsPage } from '../features/complaints/ComplaintsPage'
import { AddMechanicPage } from '../features/mechanics/AddMechanicPage'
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
        <Route path="mechanics/new" element={<AddMechanicPage />} />
        <Route path="mechanics/:id" element={<MechanicDetailPage />} />
        <Route path="mechanics/:id/complaints" element={<ComplaintsPage />} />
        <Route path="complaints" element={<ComplaintsIndexPage />} />
        <Route path="assistant" element={<AssistantUsagePage />} />
      </Route>
      <Route path="*" element={<Navigate to="/" replace />} />
    </Routes>
  )
}
