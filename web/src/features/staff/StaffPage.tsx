import { useState, type FormEvent } from 'react'
import { Link } from 'react-router'
import { changeStaffRole, issueStaff, listStaff, newStaffCode, removeStaff } from '../../api/admin'
import { ApiError } from '../../api/client'
import { looksLikeEmail } from '../../domain/auth'
import { timeAgo } from '../../domain/mechanics'
import { ROLE_HELP, ROLE_LABEL } from '../../domain/roles'
import type { StaffCode, StaffMember, StaffRole } from '../../domain/types'
import { useAuth } from '../auth/authContext'
import { Loading } from '../common/Loading'
import { OneTimeCode } from '../common/OneTimeCode'
import { useApi } from '../common/useApi'
import { useToast } from '../common/useToast'
import { ConfirmDialog } from '../mechanics/ConfirmDialog'
import { MoreMenu } from '../mechanics/MoreMenu'
import { ToolIcon } from '../common/ToolIcon'

const ROLES: StaffRole[] = ['owner', 'reviewer', 'viewer']
const STATUS: Record<StaffMember['status'], string> = {
  active: 'Active',
  invited: 'Invited',
  removed: 'Access removed',
}

const message = (err: unknown) => (err instanceof ApiError ? err.message : 'Something went wrong. Please try again.')

/** #226, Owners only: who can use the console, and with which role. */
export function StaffPage() {
  const { session } = useAuth()
  const token = session?.token ?? ''
  const { state, reload } = useApi<StaffMember[]>(listStaff, 'staff', 'Could not load staff.')
  const { toast, showToast } = useToast()
  const [adding, setAdding] = useState(false)
  const [code, setCode] = useState<{ name: string; invite: StaffCode } | null>(null)
  const [removing, setRemoving] = useState<StaffMember | null>(null)
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  async function setRole(s: StaffMember, role: StaffRole) {
    setError(null)
    try {
      await changeStaffRole(token, s.id, role)
      showToast(`${s.full_name} is now ${ROLE_LABEL[role].toLowerCase() === 'owner' ? 'an' : 'a'} ${ROLE_LABEL[role]}.`)
      reload()
    } catch (err) {
      setError(message(err))
    }
  }

  async function remove() {
    if (!removing) return
    setBusy(true)
    setError(null)
    try {
      await removeStaff(token, removing.id)
      showToast(`${removing.full_name} can no longer use the console.`)
      setRemoving(null)
      reload()
    } catch (err) {
      setError(message(err))
      setRemoving(null)
    } finally {
      setBusy(false)
    }
  }

  async function freshCode(s: StaffMember) {
    setError(null)
    try {
      setCode({ name: s.full_name, invite: await newStaffCode(token, s.id) })
    } catch (err) {
      setError(message(err))
    }
  }

  return (
    <>
      {toast}
      <div className="page-head">
        <div>
          <h1>Staff</h1>
          <p className="muted">Who can use this console, and what they can do.</p>
        </div>
        {!adding && (
          <button
            type="button"
            className="cta"
            onClick={() => {
              setAdding(true)
              setCode(null)
            }}
          >
            <span className="cta-plus" aria-hidden="true">
              <svg viewBox="0 0 24 24">
                <path d="M12 5v14M5 12h14" />
              </svg>
            </span>
            Add staff
          </button>
        )}
      </div>

      {error && (
        <p role="alert" className="error">
          {error}
        </p>
      )}

      {code && (
        <OneTimeCode
          title={`Sign-in code for ${code.name}`}
          code={code.invite.code}
          expiresAt={code.invite.expires_at}
        />
      )}
      {code && (
        <p className="small">
          Give them this code and the link to <strong>/set-password</strong> on this console. They choose their own
          password; nobody else ever knows it.
        </p>
      )}

      {adding && (
        <AddStaff
          onCancel={() => setAdding(false)}
          onCreated={(name, invite) => {
            setAdding(false)
            setCode({ name, invite })
            reload()
          }}
        />
      )}

      {state.kind === 'loading' && <Loading label="Loading staff…" />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {state.message}{' '}
          <button type="button" className="link" onClick={reload}>
            Try again
          </button>
        </div>
      )}
      {state.kind === 'ready' && (
        <div className="table-wrap">
          <table>
            <caption className="visually-hidden">Staff</caption>
            <thead>
              <tr>
                <th scope="col">Name</th>
                <th scope="col">Role</th>
                <th scope="col">Status</th>
                <th scope="col">Last signed in</th>
                <th scope="col">
                  <span className="visually-hidden">Actions</span>
                </th>
              </tr>
            </thead>
            <tbody>
              {state.data.map((s) => {
                const isMe = s.id === session?.user.id
                return (
                  <tr key={s.id}>
                    <th scope="row">
                      {s.full_name}
                      {isMe && <span className="muted small"> (you)</span>}
                      <span className="muted small block">{s.email}</span>
                    </th>
                    <td>
                      {s.role ? (
                        <>
                          <label className="visually-hidden" htmlFor={`role-${s.id}`}>
                            Role for {s.full_name}
                          </label>
                          <select id={`role-${s.id}`} value={s.role} onChange={(e) => setRole(s, e.target.value as StaffRole)}>
                            {ROLES.map((r) => (
                              <option key={r} value={r}>
                                {ROLE_LABEL[r]}
                              </option>
                            ))}
                          </select>
                        </>
                      ) : (
                        '—'
                      )}
                    </td>
                    <td>
                      <span className={`chip status-${s.status}`}>{STATUS[s.status]}</span>
                    </td>
                    <td>{s.last_sign_in_at ? timeAgo(s.last_sign_in_at) : 'Not yet'}</td>
                    <td>
                      {s.status !== 'removed' && !isMe && (
                        <MoreMenu
                          items={[
                            ...(s.status === 'invited' ? [{ label: 'New sign-in code', onSelect: () => freshCode(s) }] : []),
                            { label: 'Remove access', onSelect: () => setRemoving(s), danger: true },
                          ]}
                        />
                      )}
                    </td>
                  </tr>
                )
              })}
            </tbody>
          </table>
        </div>
      )}

      {removing && (
        <ConfirmDialog
          title={`Remove ${removing.full_name}'s access?`}
          confirmLabel="Remove access"
          busyLabel="Removing…"
          busy={busy}
          onConfirm={remove}
          onCancel={() => setRemoving(null)}
        >
          <p>They'll be signed out straight away and can't log in again. Their past changes stay in each listing's history.</p>
        </ConfirmDialog>
      )}

      <p className="muted small">
        <Link to="/set-password">Set your password</Link> is where new staff enter their code.
      </p>
    </>
  )
}

function AddStaff({ onCancel, onCreated }: { onCancel: () => void; onCreated: (name: string, invite: StaffCode) => void }) {
  const { session } = useAuth()
  const [name, setName] = useState('')
  const [email, setEmail] = useState('')
  const [role, setRole] = useState<StaffRole | ''>('')
  const [saving, setSaving] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const emailBad = email.trim() !== '' && !looksLikeEmail(email)
  const ready = name.trim() !== '' && looksLikeEmail(email) && role !== ''

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!session || !role || !ready) return
    setSaving(true)
    setError(null)
    try {
      const res = await issueStaff(session.token, { full_name: name.trim(), email: email.trim(), role })
      onCreated(res.staff.full_name, res.invite)
    } catch (err) {
      setError(message(err))
      setSaving(false)
    }
  }

  return (
    <form className="side-card add-staff" onSubmit={submit} noValidate aria-labelledby="add-staff-title">
      <h2 id="add-staff-title">Add staff</h2>
      {error && (
        <p role="alert" className="error">
          {error}
        </p>
      )}
      <div className="field">
        <label htmlFor="staff-name">Full name</label>
        <input id="staff-name" value={name} maxLength={120} onChange={(e) => setName(e.target.value)} />
      </div>
      <div className="field">
        <label htmlFor="staff-email">Work email</label>
        <input
          id="staff-email"
          type="email"
          value={email}
          aria-invalid={emailBad}
          aria-describedby={emailBad ? 'staff-email-error' : undefined}
          onChange={(e) => setEmail(e.target.value)}
        />
        {emailBad && (
          <p id="staff-email-error" className="field-error">
            Enter a full email address, e.g. kofi@nkenten.com.
          </p>
        )}
      </div>
      <fieldset className="role-options">
        <legend>Role</legend>
        {ROLES.map((r) => (
          <label key={r} className="role-option">
            <input type="radio" name="staff-role" value={r} checked={role === r} onChange={() => setRole(r)} />
            <span>
              <strong>{ROLE_LABEL[r]}</strong>
              <span className="muted small block">{ROLE_HELP[r]}</span>
            </span>
          </label>
        ))}
      </fieldset>
      <div className="actions">
        <button type="submit" disabled={!ready || saving}>
          <ToolIcon name={saving ? 'gear' : 'key'} />
          {saving ? 'Creating…' : 'Create account'}
        </button>
        <button type="button" className="link cancel-link" onClick={onCancel}>
          Cancel
        </button>
      </div>
    </form>
  )
}
