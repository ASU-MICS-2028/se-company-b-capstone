import { NavLink, Outlet, useLocation } from 'react-router'
import { HealthStatus } from '../HealthStatus'
import { canChange, isOwner, ROLE_LABEL, staffRole, VIEW_ONLY } from '../domain/roles'
import { useAuth } from '../features/auth/authContext'

type Item = { to: string; label: string; icon: string; owner?: boolean; end?: boolean }

// Simple line icons (24×24), drawn with strokes in index.css.
const ICONS = {
  overview: 'M4 15a8 8 0 0 1 16 0M12 15l4-4M3 19h18',
  listings: 'M14.7 6.3a4 4 0 0 0-5.4 5.4L3 18v3h3l6.3-6.3a4 4 0 0 0 5.4-5.4l-2.6 2.6-2.4-.6-.6-2.4z',
  complaints: 'M12 3 2 21h20L12 3zM12 10v5M12 18v.5',
  usage: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
  users: 'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21a7 7 0 0 1 14 0M17 11a3 3 0 1 0 0-6M22 21a6 6 0 0 0-4-5.6',
  staff: 'M12 3l7 3v5c0 4.5-3 8.5-7 10-4-1.5-7-5.5-7-10V6l7-3zM9 12l2 2 4-4',
}

const ITEMS: Item[] = [
  { to: '/', label: 'Overview', icon: ICONS.overview, end: true },
  { to: '/listings', label: 'Listings', icon: ICONS.listings },
  { to: '/complaints', label: 'Complaints', icon: ICONS.complaints },
  { to: '/usage', label: 'Usage', icon: ICONS.usage },
  { to: '/users', label: 'Users', icon: ICONS.users, owner: true },
  { to: '/staff', label: 'Staff', icon: ICONS.staff, owner: true },
]

/** Figma H1/H2: the left sidebar around every signed-in page. <Outlet /> is where the page goes. */
export function AdminLayout() {
  const { session, signOut } = useAuth()
  const { pathname } = useLocation()
  const user = session?.user
  const role = staffRole(user)
  // A listing's detail and complaints pages belong under Listings or Complaints.
  const section = pathname.endsWith('/complaints') ? '/complaints' : pathname.startsWith('/mechanics') ? '/listings' : null

  return (
    <div className="shell">
      <a href="#main" className="skip-link">
        Skip to content
      </a>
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
          {ITEMS.filter((i) => !i.owner || isOwner(user)).map((i) => (
            <NavLink
              key={i.to}
              to={i.to}
              end={i.end}
              className={({ isActive }) => `nav-item${isActive || section === i.to ? ' active' : ''}`}
              aria-current={section === i.to ? 'page' : undefined}
            >
              <svg className="nav-icon" viewBox="0 0 24 24" aria-hidden="true">
                <path d={i.icon} />
              </svg>
              {i.label}
            </NavLink>
          ))}
        </nav>

        <div className="sidebar-foot">
          <span className="who">{user?.full_name}</span>
          {role && <span className="role-badge">{ROLE_LABEL[role]}</span>}
          <button type="button" className="link" onClick={signOut}>
            Sign out
          </button>
          <div className="health">
            <HealthStatus />
          </div>
          <a className="credit" href="https://storyset.com/" target="_blank" rel="noreferrer">
            Illustrations by Storyset
          </a>
        </div>
      </aside>

      <main className="content" id="main" tabIndex={-1}>
        {!canChange(user) && (
          <p className="view-only" role="note">
            {VIEW_ONLY}
          </p>
        )}
        <Outlet />
      </main>
    </div>
  )
}
