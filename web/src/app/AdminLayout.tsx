import { NavLink, Outlet } from 'react-router'
import { HealthStatus } from '../HealthStatus'
import { useAuth } from '../features/auth/authContext'

/** Figma H1/H2: the left sidebar around every signed-in page. <Outlet /> is where the page goes. */
export function AdminLayout() {
  const { session, signOut } = useAuth()
  return (
    <div className="shell">
      <aside className="sidebar">
        <div className="brand">
          <span className="brand-mark" aria-hidden="true">
            <svg viewBox="0 0 24 24" width="24" height="24">
              <circle cx="12" cy="3" r="2.2" fill="#e8892b" />
              <circle cx="12" cy="9" r="2.2" fill="#d9542b" />
              <circle cx="12" cy="15" r="2.2" fill="#c43b2a" />
              <circle cx="12" cy="21" r="2.2" fill="#e8892b" />
              <circle cx="6" cy="12" r="2.2" fill="#e8892b" />
              <circle cx="18" cy="12" r="2.2" fill="#d9542b" />
            </svg>
          </span>
          <span className="brand-name">NKENTEN</span>
        </div>
        <p className="brand-sub">Admin</p>

        <nav aria-label="Admin">
          <NavLink to="/" className={({ isActive }) => `nav-item${isActive ? ' active' : ''}`}>
            <svg className="nav-icon" viewBox="0 0 24 24" aria-hidden="true">
              <path d="M14.7 6.3a4 4 0 0 0-5.4 5.4L3 18v3h3l6.3-6.3a4 4 0 0 0 5.4-5.4l-2.6 2.6-2.4-.6-.6-2.4z" />
            </svg> Listings
          </NavLink>
          <span className="nav-item disabled" aria-disabled="true" title="Complaints come after the demo (#126)">
            <svg className="nav-icon" viewBox="0 0 24 24" aria-hidden="true">
              <path d="M12 3 2 21h20L12 3zM12 10v5M12 18v.5" />
            </svg> Complaints <span className="soon">Soon</span>
          </span>
        </nav>

        <div className="sidebar-foot">
          <span className="who">{session?.user.full_name}</span>
          <button type="button" className="link" onClick={signOut}>
            Sign out
          </button>
          <div className="health">
            <HealthStatus />
          </div>
        </div>
      </aside>

      <main className="content">
        <Outlet />
      </main>
    </div>
  )
}
