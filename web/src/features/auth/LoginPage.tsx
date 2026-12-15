import { useState, type FormEvent } from 'react'
import { Navigate, useLocation } from 'react-router'
import { ApiError } from '../../api/client'
import { looksLikeEmail, WRONG_DETAILS } from '../../domain/auth'
import { NotAdminError, useAuth } from './authContext'
import { ToolIcon } from '../common/ToolIcon'

function messageFor(err: unknown): string {
  if (err instanceof ApiError) return err.code === 'invalid_credentials' ? WRONG_DETAILS : err.message
  return 'Something went wrong. Please try again.'
}

/** Figma H0 (staff log in), H0e (wrong details) and H00 (no access). Staff log in with email for now. */
export function LoginPage() {
  const { session, signIn } = useAuth()
  const location = useLocation()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)
  const [refused, setRefused] = useState(false)
  const [submitting, setSubmitting] = useState(false)

  // Already signed in (or just signed in): go to the page they asked for.
  if (session) {
    const from = (location.state as { from?: string } | null)?.from ?? '/'
    return <Navigate to={from} replace />
  }

  async function handleSubmit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault() // stop the browser reloading the page
    setError(null)
    setSubmitting(true)
    try {
      await signIn(email.trim(), password)
    } catch (err) {
      if (err instanceof NotAdminError) setRefused(true)
      else setError(messageFor(err))
      setSubmitting(false)
    }
  }

  if (refused) {
    return (
      <main className="no-access">
        <div className="no-access-card">
          <span className="avatar" aria-hidden="true">
            <svg viewBox="0 0 24 24" width="22" height="22">
              <circle cx="12" cy="8" r="4" />
              <path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6" />
            </svg>
          </span>
          <h1>This page is for Nkenten staff</h1>
          <p className="muted">This account doesn't have staff access. Log in with a staff account to continue.</p>
          <button
            type="button"
            onClick={() => {
              setRefused(false)
              setPassword('')
            }}
          >
            Log in as staff
          </button>
        </div>
      </main>
    )
  }

  const canSubmit = looksLikeEmail(email) && password.length > 0 && !submitting

  return (
    <div className="login-split">
      <div className="brand-panel">
        <img src="/brand-panel.jpg" alt="" />
        <span className="visually-hidden">Nkenten AutoCare Admin</span>
      </div>

      <main className="login-side">
        <div className="login-card">
          <h1>Staff log in</h1>
          <p className="muted small">For the Nkenten team. Drivers and mechanics use the AutoCare app on their phone.</p>

          {error && (
            <p role="alert" className="error">
              <span aria-hidden="true">⚠ </span>
              {error}
            </p>
          )}

          <form onSubmit={handleSubmit} noValidate>
            <label htmlFor="email">Work email</label>
            <input
              id="email"
              type="email"
              autoComplete="username"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />

            <label htmlFor="password">Password</label>
            <input
              id="password"
              type="password"
              autoComplete="current-password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
            />

            <button type="submit" disabled={!canSubmit}>
              <ToolIcon name={submitting ? 'gear' : 'key'} />
              {submitting ? 'Logging in…' : 'Log in'}
            </button>
          </form>

          <p className="muted small center">Forgot your password? Ask another Nkenten admin to reset it.</p>
        </div>
      </main>
    </div>
  )
}
