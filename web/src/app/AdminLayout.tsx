import { useEffect, useState } from 'react'
import { NavLink, Outlet, useLocation } from 'react-router'
import { HealthStatus } from '../HealthStatus'
import { canChange, isOwner, staffRole } from '../domain/roles'
import { useAuth } from '../features/auth/authContext'
import { useT } from '../i18n/i18nContext'
import { LanguageToggle } from '../i18n/LanguageToggle'

type NavKey = 'navOverview' | 'navListings' | 'navComplaints' | 'navUsage' | 'navUsers' | 'navStaff' | 'navAssistant'
type Item = { to: string; label: NavKey; icon: string; owner?: boolean; end?: boolean }

// Simple line icons (24×24), drawn with strokes in index.css.
const ICONS = {
  overview: 'M4 15a8 8 0 0 1 16 0M12 15l4-4M3 19h18',
  listings: 'M14.7 6.3a4 4 0 0 0-5.4 5.4L3 18v3h3l6.3-6.3a4 4 0 0 0 5.4-5.4l-2.6 2.6-2.4-.6-.6-2.4z',
  complaints: 'M12 3 2 21h20L12 3zM12 10v5M12 18v.5',
  usage: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
  users: 'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21a7 7 0 0 1 14 0M17 11a3 3 0 1 0 0-6M22 21a6 6 0 0 0-4-5.6',
  assistant: 'M4 5h16v11H9l-5 4V5zM8 10h8M8 13h5',
  staff: 'M12 3l7 3v5c0 4.5-3 8.5-7 10-4-1.5-7-5.5-7-10V6l7-3zM9 12l2 2 4-4',
}

const ITEMS: Item[] = [
  { to: '/', label: 'navOverview', icon: ICONS.overview, end: true },
  { to: '/listings', label: 'navListings', icon: ICONS.listings },
  { to: '/complaints', label: 'navComplaints', icon: ICONS.complaints },
  { to: '/usage', label: 'navUsage', icon: ICONS.usage },
  { to: '/assistant', label: 'navAssistant', icon: ICONS.assistant },
  { to: '/users', label: 'navUsers', icon: ICONS.users, owner: true },
  { to: '/staff', label: 'navStaff', icon: ICONS.staff, owner: true },
]

/** Figma H1/H2: the left sidebar around every signed-in page. <Outlet /> is where the page goes. */
export function AdminLayout() {
  const { session, signOut } = useAuth()
  const { pathname } = useLocation()
  const t = useT()
  const user = session?.user
  const role = staffRole(user)
  // A listing's detail and complaints pages belong under Listings or Complaints.
  const section = pathname.endsWith('/complaints') ? '/complaints' : pathname.startsWith('/mechanics') ? '/listings' : null
  // On phones the sidebar is a drawer behind a Menu button (index.css, max-width 800px).
  const [menu, setMenu] = useState<{ open: boolean; at: string }>({ open: false, at: pathname })
  const menuOpen = menu.open && menu.at === pathname // moving to another page closes it
  const setMenuOpen = (open: boolean) => setMenu({ open, at: pathname })
  useEffect(() => {
    if (!menuOpen) return
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && setMenu((m) => ({ ...m, open: false }))
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [menuOpen])

  return (
    <div className="shell">
      <a href="#main" className="skip-link">
        {t.skipToContent}
      </a>
      <aside className={menuOpen ? 'sidebar menu-open' : 'sidebar'}>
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
        <p className="brand-sub">{t.brandSub}</p>
        <button
          type="button"
          className="menu-button"
          aria-expanded={menuOpen}
          aria-controls="admin-menu"
          onClick={() => setMenuOpen(!menuOpen)}
        >
          <svg viewBox="0 0 24 24" aria-hidden="true" className="menu-icon">
            <path d={menuOpen ? 'M6 6l12 12M18 6 6 18' : 'M4 7h16M4 12h16M4 17h16'} />
          </svg>
          {menuOpen ? t.menuClose : t.menuOpen}
        </button>

        <div className="drawer" id="admin-menu">
        <nav aria-label={t.navLabel}>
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
              {t[i.label]}
            </NavLink>
          ))}
        </nav>

        <div className="sidebar-foot">
          <span className="who">{user?.full_name}</span>
          {role && <span className="role-badge">{t.roleLabels[role]}</span>}
          <button type="button" className="link" onClick={signOut}>
            {t.signOut}
          </button>
          <LanguageToggle />
          <div className="health">
            <HealthStatus />
          </div>
          <a className="credit" href="https://storyset.com/" target="_blank" rel="noreferrer">
            {t.storysetCredit}
          </a>
        </div>
        </div>
      </aside>
      {menuOpen && <div className="drawer-backdrop" aria-hidden="true" onClick={() => setMenuOpen(false)} />}

      <main className="content" id="main" tabIndex={-1}>
        {!canChange(user) && (
          <p className="view-only" role="note">
            {t.viewOnly}
          </p>
        )}
        <Outlet />
      </main>
    </div>
  )
}
