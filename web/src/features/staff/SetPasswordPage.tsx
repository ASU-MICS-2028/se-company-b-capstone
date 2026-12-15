import { useState, type FormEvent } from 'react'
import { Navigate } from 'react-router'
import { checkStaffCode } from '../../api/auth'
import { ApiError } from '../../api/client'
import { ROLE_LABEL } from '../../domain/roles'
import type { StaffRole } from '../../domain/types'
import { useAuth } from '../auth/authContext'
import { ToolIcon } from '../common/ToolIcon'

const MIN_PASSWORD = 8

/** #226: a new staff member enters their one-time code and chooses a password. */
export function SetPasswordPage() {
  const { session, acceptInvite } = useAuth()
  const [code, setCode] = useState('')
  const [who, setWho] = useState<{ full_name: string; role: StaffRole } | null>(null)
  const [password, setPassword] = useState('')
  const [again, setAgain] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)

  if (session) return <Navigate to="/" replace />

  const codeReady = code.replace(/[\s-]/g, '').length === 12
  const tooShort = password !== '' && password.length < MIN_PASSWORD
  const mismatch = again !== '' && again !== password
  const passwordReady = password.length >= MIN_PASSWORD && again === password

  async function check(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!codeReady) return
    setBusy(true)
    setError(null)
    try {
      setWho(await checkStaffCode(code))
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Something went wrong. Please try again.')
    } finally {
      setBusy(false)
    }
  }

  async function accept(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!passwordReady) return
    setBusy(true)
    setError(null)
    try {
      await acceptInvite(code, password)
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Something went wrong. Please try again.')
      setBusy(false)
    }
  }

  return (
    <div className="login-split">
      <div className="brand-panel">
        <img src="/brand-panel.jpg" alt="" />
      </div>
      <main className="login-side">
        <section className="login-card">
        <h1>Set your password</h1>
        {error && (
          <p role="alert" className="error">
            {error}
          </p>
        )}
        {!who ? (
          <form onSubmit={check} noValidate>
            <p className="muted">Enter the 12-character code an Owner gave you.</p>
            <div className="field">
              <label htmlFor="code">Sign-in code</label>
              <input
                id="code"
                autoComplete="one-time-code"
                autoCapitalize="characters"
                placeholder="XXXX-XXXX-XXXX"
                value={code}
                onChange={(e) => setCode(e.target.value)}
              />
            </div>
            <button type="submit" disabled={!codeReady || busy}>
              {busy ? 'Checking…' : 'Continue'}
              <ToolIcon name={busy ? 'gear' : 'right'} />
            </button>
          </form>
        ) : (
          <form onSubmit={accept} noValidate>
            <p>
              Welcome, {who.full_name}. You're joining as <strong>{ROLE_LABEL[who.role]}</strong>.
            </p>
            <div className="field">
              <label htmlFor="new-password">New password</label>
              <input
                id="new-password"
                type="password"
                autoComplete="new-password"
                value={password}
                aria-invalid={tooShort}
                aria-describedby="password-help"
                onChange={(e) => setPassword(e.target.value)}
              />
              <p id="password-help" className={tooShort ? 'field-error' : 'muted small'}>
                At least {MIN_PASSWORD} characters.
              </p>
            </div>
            <div className="field">
              <label htmlFor="again">Type it again</label>
              <input
                id="again"
                type="password"
                autoComplete="new-password"
                value={again}
                aria-invalid={mismatch}
                aria-describedby={mismatch ? 'again-error' : undefined}
                onChange={(e) => setAgain(e.target.value)}
              />
              {mismatch && (
                <p id="again-error" className="field-error">
                  The two passwords don't match.
                </p>
              )}
            </div>
            <button type="submit" disabled={!passwordReady || busy}>
              <ToolIcon name={busy ? 'gear' : 'key'} />
              {busy ? 'Saving…' : 'Set password and sign in'}
            </button>
          </form>
        )}
        </section>
      </main>
    </div>
  )
}
