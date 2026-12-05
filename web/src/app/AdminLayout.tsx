import { Outlet } from 'react-router'
import { HealthStatus } from '../HealthStatus'
import { useAuth } from '../features/auth/authContext'

/** The frame around every signed-in page. <Outlet /> is where the page goes. */
export function AdminLayout() {
  const { session, signOut } = useAuth()
  return (
    <div className="layout">
      <header className="topbar">
        <strong>AutoCare Admin</strong>
        <span className="muted">{session?.user.full_name}</span>
        <button type="button" className="link" onClick={signOut}>
          Sign out
        </button>
      </header>
      <main>
        <Outlet />
      </main>
      <footer className="muted">
        <HealthStatus />
      </footer>
    </div>
  )
}
