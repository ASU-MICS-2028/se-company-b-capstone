import { useState, type FormEvent } from 'react'
import { useSearchParams } from 'react-router'
import { listUsers } from '../../api/admin'
import { formatDate, timeAgo } from '../../domain/mechanics'
import { ROLE_LABEL } from '../../domain/roles'
import type { Page, UserRow } from '../../domain/types'
import { EmptyState, Loading } from '../common/Loading'
import { useApi } from '../common/useApi'
import { ToolIcon } from '../common/ToolIcon'

const PAGE_SIZE = 20
const ROLES = [
  { value: '', label: 'Everyone' },
  { value: 'driver', label: 'Drivers' },
  { value: 'mechanic', label: 'Mechanics' },
  { value: 'admin', label: 'Staff' },
]

function roleText(u: UserRow): string {
  if (u.role === 'admin') return u.staff_role ? `Staff · ${ROLE_LABEL[u.staff_role]}` : 'Staff · no access'
  return u.role === 'driver' ? 'Driver' : 'Mechanic'
}

/**
 * #226, Owners only. As little personal data as possible: contact details are masked, there
 * are no car details or locations, and search needs an exact email or phone number.
 */
export function UsersPage() {
  const [page, setPage] = useState(1)
  const [params] = useSearchParams()
  const [role, setRole] = useState(() => ROLES.find((r) => r.value === params.get('role'))?.value ?? '')
  const [draft, setDraft] = useState('')
  const [q, setQ] = useState('')
  const { state, reload } = useApi<Page<UserRow>>(
    (t) => listUsers(t, { page, pageSize: PAGE_SIZE, role, q }),
    `${page}|${role}|${q}`,
    'Could not load users.',
  )

  function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    setQ(draft.trim())
    setPage(1)
  }

  const pages = state.kind === 'ready' ? Math.max(1, Math.ceil(state.data.total / PAGE_SIZE)) : 1

  return (
    <>
      <h1>Users</h1>
      <p className="muted page-intro">
        Everyone with an AutoCare account. Contact details are partly hidden to protect people's privacy.
      </p>

      <div className="toolbar">
        <label className="inline-field">
          <span>Show</span>
          <select
            value={role}
            onChange={(e) => {
              setRole(e.target.value)
              setPage(1)
            }}
          >
            {ROLES.map((r) => (
              <option key={r.value} value={r.value}>
                {r.label}
              </option>
            ))}
          </select>
        </label>
        <form className="search" role="search" onSubmit={search}>
          <label htmlFor="user-search" className="visually-hidden">
            Find by exact email or phone
          </label>
          <input
            id="user-search"
            type="search"
            placeholder="Exact email or phone, e.g. 024 123 4567"
            value={draft}
            aria-describedby="search-help"
            onChange={(e) => setDraft(e.target.value)}
          />
          <button type="submit" disabled={!draft.trim()}>
            <ToolIcon name="search" />
            Find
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
              Clear
            </button>
          )}
        </form>
      </div>
      <p id="search-help" className="muted small">
        Search needs the whole email or phone number, so the list can't be used to look people up by guesswork.
      </p>

      {state.kind === 'loading' && <Loading label="Loading users…" />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {state.message}{' '}
          <button type="button" className="link" onClick={reload}>
            Try again
          </button>
        </div>
      )}
      {state.kind === 'ready' && state.data.items.length === 0 && (
        <EmptyState title={q ? 'No one with that email or phone' : 'No users yet'}>
          {q ? 'Check the whole email or number and try again.' : undefined}
        </EmptyState>
      )}
      {state.kind === 'ready' && state.data.items.length > 0 && (
        <>
          <p className="muted small" aria-live="polite">
            {state.data.total} {state.data.total === 1 ? 'person' : 'people'}
          </p>
          <div className="table-wrap">
            <table>
              <caption className="visually-hidden">Users</caption>
              <thead>
                <tr>
                  <th scope="col">Name</th>
                  <th scope="col">Role</th>
                  <th scope="col">Contact</th>
                  <th scope="col">Joined</th>
                  <th scope="col">Last signed in</th>
                  <th scope="col">Cars</th>
                  <th scope="col">Services logged</th>
                </tr>
              </thead>
              <tbody>
                {state.data.items.map((u) => (
                  <tr key={u.id}>
                    <th scope="row">{u.full_name}</th>
                    <td>{roleText(u)}</td>
                    <td className="masked">
                      {u.email && <span>{u.email}</span>}
                      {u.phone && <span>{u.phone}</span>}
                    </td>
                    <td>{formatDate(u.joined_at.slice(0, 10))}</td>
                    <td>{u.last_sign_in_at ? timeAgo(u.last_sign_in_at) : 'Not yet'}</td>
                    <td>{u.vehicles}</td>
                    <td>{u.services_logged}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {pages > 1 && (
            <nav className="pager" aria-label="Pages">
              <button type="button" className="secondary" disabled={page <= 1} onClick={() => setPage(page - 1)}>
                <ToolIcon name="left" />
                Previous
              </button>
              <span>
                Page {page} of {pages}
              </span>
              <button type="button" className="secondary" disabled={page >= pages} onClick={() => setPage(page + 1)}>
                Next
                <ToolIcon name="right" />
              </button>
            </nav>
          )}
        </>
      )}
    </>
  )
}
