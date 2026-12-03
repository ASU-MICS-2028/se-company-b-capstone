import type { ReactNode } from 'react'
import { Navigate, useLocation } from 'react-router'
import { isAdmin } from '../../domain/auth'
import { useAuth } from './authContext'

/** Route guard: like the go_router redirect in the Flutter app. */
export function RequireAdmin({ children }: { children: ReactNode }) {
  const { session } = useAuth()
  const location = useLocation()
  if (!session || !isAdmin(session.user)) {
    return <Navigate to="/login" replace state={{ from: location.pathname }} />
  }
  return children
}
