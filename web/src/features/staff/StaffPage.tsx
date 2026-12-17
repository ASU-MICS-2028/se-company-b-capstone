import { useState, type FormEvent } from 'react'
import { Link } from 'react-router'
import { changeStaffRole, issueStaff, listStaff, newStaffCode, removeStaff } from '../../api/admin'
import { looksLikeEmail } from '../../domain/auth'
import { timeAgo } from '../../domain/mechanics'
import type { StaffCode, StaffMember, StaffRole } from '../../domain/types'
import { useAuth } from '../auth/authContext'
import { Loading } from '../common/Loading'
import { OneTimeCode } from '../common/OneTimeCode'
import { useApi } from '../common/useApi'
import { useToast } from '../common/useToast'
import { ConfirmDialog } from '../mechanics/ConfirmDialog'
import { MoreMenu } from '../mechanics/MoreMenu'
import { ToolIcon } from '../common/ToolIcon'
import { useT } from '../../i18n/i18nContext'
import { errorText } from '../../i18n/errors'
import { Avatar } from '../common/Avatar'

const ROLES: StaffRole[] = ['owner', 'reviewer', 'viewer']

/** #226, Owners only: who can use the console, and with which role. */
export function StaffPage() {
  const { session } = useAuth()
  const t = useT()
  const message = (err: unknown) => errorText(t, err)
  const token = session?.token ?? ''
  const { state, reload } = useApi<StaffMember[]>(listStaff, 'staff', t.loadStaffError)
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
      showToast(t.roleChangedToast(s.full_name, t.roleLabels[role]))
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
      showToast(t.removedToast(removing.full_name))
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
          <h1>{t.staffTitle}</h1>
          <p className="muted">{t.staffIntro}</p>
          {state.kind === 'ready' && (
            <p className="small staff-summary">
              {t.staffSummary(
                state.data.filter((s) => s.status === 'active').length,
                state.data.filter((s) => s.status === 'invited').length,
              )}
            </p>
          )}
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
            {t.addStaff}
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
          title={t.codeFor(code.name)}
          code={code.invite.code}
          expiresAt={code.invite.expires_at}
        />
      )}
      {code && (
        <p className="small">
          {t.codeHandover}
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

      {state.kind === 'loading' && <Loading label={t.loadingStaff} />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {state.message}{' '}
          <button type="button" className="link" onClick={reload}>
            {t.tryAgain}
          </button>
        </div>
      )}
      {state.kind === 'ready' && (
        <div className="table-wrap">
          <table>
            <caption className="visually-hidden">{t.staffTitle}</caption>
            <thead>
              <tr>
                <th scope="col">{t.colName}</th>
                <th scope="col">{t.colRole}</th>
                <th scope="col">{t.colStatus}</th>
                <th scope="col">{t.colLastSignIn}</th>
                <th scope="col">
                  <span className="visually-hidden">{t.colActions}</span>
                </th>
              </tr>
            </thead>
            <tbody>
              {state.data.map((s) => {
                const isMe = s.id === session?.user.id
                return (
                  <tr key={s.id}>
                    <th scope="row">
                      <div className="garage-cell">
                      <Avatar name={s.full_name} id={s.id} />
                      <div>
                      <span className="person-name">{s.full_name}</span>
                      {isMe && <span className="muted small"> {t.you}</span>}
                      <span className="muted small block">{s.email}</span>
                      </div>
                      </div>
                    </th>
                    <td data-label={t.colRole}>
                      {s.role ? (
                        <>
                          <label className="visually-hidden" htmlFor={`role-${s.id}`}>
                            {t.roleFor(s.full_name)}
                          </label>
                          <select id={`role-${s.id}`} value={s.role} onChange={(e) => setRole(s, e.target.value as StaffRole)}>
                            {ROLES.map((r) => (
                              <option key={r} value={r}>
                                {t.roleLabels[r]}
                              </option>
                            ))}
                          </select>
                        </>
                      ) : (
                        '—'
                      )}
                    </td>
                    <td data-label={t.colStatus}>
                      <span className={`chip status-${s.status}`}>{t.staffStatus[s.status]}</span>
                    </td>
                    <td data-label={t.colLastSignIn}>{s.last_sign_in_at ? timeAgo(s.last_sign_in_at, new Date(), t) : t.notYet}</td>
                    <td className="row-actions">
                      {s.status !== 'removed' && !isMe && (
                        <MoreMenu
                          items={[
                            ...(s.status === 'invited' ? [{ label: t.newCode, onSelect: () => freshCode(s) }] : []),
                            { label: t.removeAccess, onSelect: () => setRemoving(s), danger: true },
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
          title={t.removeTitle(removing.full_name)}
          confirmLabel={t.removeAccess}
          busyLabel={t.removing}
          busy={busy}
          onConfirm={remove}
          onCancel={() => setRemoving(null)}
        >
          <p>{t.removeBody}</p>
        </ConfirmDialog>
      )}

      <p className="muted small">
        <Link to="/set-password">{t.setPasswordTitle}</Link> {t.setPasswordHint}
      </p>
    </>
  )
}

function AddStaff({ onCancel, onCreated }: { onCancel: () => void; onCreated: (name: string, invite: StaffCode) => void }) {
  const { session } = useAuth()
  const t = useT()
  const message = (err: unknown) => errorText(t, err)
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
      <h2 id="add-staff-title">{t.addStaff}</h2>
      {error && (
        <p role="alert" className="error">
          {error}
        </p>
      )}
      <div className="field">
        <label htmlFor="staff-name">{t.fullName}</label>
        <input id="staff-name" value={name} maxLength={120} onChange={(e) => setName(e.target.value)} />
      </div>
      <div className="field">
        <label htmlFor="staff-email">{t.workEmail}</label>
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
            {t.emailBad}
          </p>
        )}
      </div>
      <fieldset className="role-options">
        <legend>{t.role}</legend>
        {ROLES.map((r) => (
          <label key={r} className="role-option">
            <input type="radio" name="staff-role" value={r} checked={role === r} onChange={() => setRole(r)} />
            <span>
              <strong>{t.roleLabels[r]}</strong>
              <span className="muted small block">{t.roleHelp[r]}</span>
            </span>
          </label>
        ))}
      </fieldset>
      <div className="actions">
        <button type="submit" disabled={!ready || saving}>
          <ToolIcon name={saving ? 'gear' : 'key'} />
          {saving ? t.creating : t.createAccount}
        </button>
        <button type="button" className="link cancel-link" onClick={onCancel}>
          {t.cancel}
        </button>
      </div>
    </form>
  )
}
