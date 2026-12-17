import { useState, type FormEvent } from 'react'
import { useSearchParams } from 'react-router'
import { listUsers } from '../../api/admin'
import { formatDate, timeAgo } from '../../domain/mechanics'
import type { Page, UserRow } from '../../domain/types'
import { EmptyState, Loading } from '../common/Loading'
import { useApi } from '../common/useApi'
import { ToolIcon } from '../common/ToolIcon'
import { useT } from '../../i18n/i18nContext'
import type { Messages } from '../../i18n/en'

const PAGE_SIZE = 20
const ROLES = [
  { value: '', label: 'everyone' },
  { value: 'driver', label: 'drivers' },
  { value: 'mechanic', label: 'mechanics' },
  { value: 'admin', label: 'staff' },
] as const

function roleText(u: UserRow, t: Messages): string {
  if (u.role === 'admin') return u.staff_role ? t.roleStaff(t.roleLabels[u.staff_role]) : t.roleStaffNoAccess
  return u.role === 'driver' ? t.roleDriver : t.roleMechanic
}

/**
 * #226, Owners only. As little personal data as possible: contact details are masked, there
 * are no car details or locations, and search needs an exact email or phone number.
 */
export function UsersPage() {
  const t = useT()
  const [page, setPage] = useState(1)
  const [params] = useSearchParams()
  const [role, setRole] = useState<string>(() => ROLES.find((r) => r.value === params.get('role'))?.value ?? '')
  const [draft, setDraft] = useState('')
  const [q, setQ] = useState('')
  const { state, reload } = useApi<Page<UserRow>>(
    (t) => listUsers(t, { page, pageSize: PAGE_SIZE, role, q }),
    `${page}|${role}|${q}`,
    t.loadUsersError,
  )

  function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    setQ(draft.trim())
    setPage(1)
  }

  const pages = state.kind === 'ready' ? Math.max(1, Math.ceil(state.data.total / PAGE_SIZE)) : 1

  return (
    <>
      <h1>{t.usersTitle}</h1>
      <p className="muted page-intro">
        {t.usersIntro}
      </p>

      <div className="toolbar">
        <label className="inline-field">
          <span>{t.show}</span>
          <select
            value={role}
            onChange={(e) => {
              setRole(e.target.value)
              setPage(1)
            }}
          >
            {ROLES.map((r) => (
              <option key={r.value} value={r.value}>
                {t[r.label]}
              </option>
            ))}
          </select>
        </label>
        <form className="search" role="search" onSubmit={search}>
          <label htmlFor="user-search" className="visually-hidden">
            {t.findLabel}
          </label>
          <input
            id="user-search"
            type="search"
            placeholder={t.findPlaceholder}
            value={draft}
            aria-describedby="search-help"
            onChange={(e) => setDraft(e.target.value)}
          />
          <button type="submit" disabled={!draft.trim()}>
            <ToolIcon name="search" />
            {t.find}
          </button>
          {q && (
            <button
              type="button"
              className="link"
              onClick={() => {
                setDraft('')
                setQ('')
                setPage(1)
              }}
            >
              {t.clear}
            </button>
          )}
        </form>
      </div>
      <p id="search-help" className="muted small">
        {t.searchHelp}
      </p>

      {state.kind === 'loading' && <Loading label={t.loadingUsers} />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {state.message}{' '}
          <button type="button" className="link" onClick={reload}>
            {t.tryAgain}
          </button>
        </div>
      )}
      {state.kind === 'ready' && state.data.items.length === 0 && (
        <EmptyState title={q ? t.noOneFound : t.noUsers}>
          {q ? t.noOneFoundBody : undefined}
        </EmptyState>
      )}
      {state.kind === 'ready' && state.data.items.length > 0 && (
        <>
          <p className="muted small" aria-live="polite">
            {t.peopleCount(state.data.total)}
          </p>
          <div className="table-wrap">
            <table>
              <caption className="visually-hidden">{t.usersTitle}</caption>
              <thead>
                <tr>
                  <th scope="col">{t.colName}</th>
                  <th scope="col">{t.colRole}</th>
                  <th scope="col">{t.colContact}</th>
                  <th scope="col">{t.colJoined}</th>
                  <th scope="col">{t.colLastSignIn}</th>
                  <th scope="col">{t.colCars}</th>
                  <th scope="col">{t.colServicesLogged}</th>
                </tr>
              </thead>
              <tbody>
                {state.data.items.map((u) => (
                  <tr key={u.id}>
                    <th scope="row">{u.full_name}</th>
                    <td data-label={t.colRole}>{roleText(u, t)}</td>
                    <td data-label={t.colContact} className="masked">
                      {u.email && <span>{u.email}</span>}
                      {u.phone && <span>{u.phone}</span>}
                    </td>
                    <td data-label={t.colJoined}>{formatDate(u.joined_at.slice(0, 10), t)}</td>
                    <td data-label={t.colLastSignIn}>{u.last_sign_in_at ? timeAgo(u.last_sign_in_at, new Date(), t) : t.notYet}</td>
                    <td data-label={t.colCars}>{u.vehicles}</td>
                    <td data-label={t.colServicesLogged}>{u.services_logged}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {pages > 1 && (
            <nav className="pager" aria-label={t.pagerAria}>
              <button type="button" className="secondary" disabled={page <= 1} onClick={() => setPage(page - 1)}>
                <ToolIcon name="left" />
                {t.previous}
              </button>
              <span>
                {t.pageOf(page, pages)}
              </span>
              <button type="button" className="secondary" disabled={page >= pages} onClick={() => setPage(page + 1)}>
                {t.next}
                <ToolIcon name="right" />
              </button>
            </nav>
          )}
        </>
      )}
    </>
  )
}
