import { useState, type FormEvent } from 'react'
import { Navigate, useLocation } from 'react-router'
import { looksLikeEmail } from '../../domain/auth'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
import { LanguageToggle } from '../../i18n/LanguageToggle'
import { NotAdminError, useAuth } from './authContext'
import { ToolIcon } from '../common/ToolIcon'

/** Figma H0 (staff log in), H0e (wrong details) and H00 (no access). Staff log in with email for now. */
export function LoginPage() {
  const { session, signIn } = useAuth()
  const t = useT()
  const location = useLocation()
  const [email, setEmail] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<unknown>(null)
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
      else setError(err ?? new Error('unknown'))
      setSubmitting(false)
    }
  }

  if (refused) {
    return (
      <main className="no-access">
        <div className="no-access-card">
          <LanguageToggle />
          <span className="avatar" aria-hidden="true">
            <svg viewBox="0 0 24 24" width="22" height="22">
              <circle cx="12" cy="8" r="4" />
              <path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6" />
            </svg>
          </span>
          <h1>{t.noAccessTitle}</h1>
          <p className="muted">{t.noAccessBody}</p>
          <button
            type="button"
            onClick={() => {
              setRefused(false)
              setPassword('')
            }}
          >
            {t.logInAsStaff}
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
        <span className="visually-hidden">{t.brandAlt}</span>
      </div>

      <main className="login-side">
        <div className="login-card">
          <LanguageToggle />
          <h1>{t.loginTitle}</h1>
          <p className="muted small">{t.loginIntro}</p>

          {error !== null && (
            <p role="alert" className="error">
              <span aria-hidden="true">⚠ </span>
              {errorText(t, error)}
            </p>
          )}

          <form onSubmit={handleSubmit} noValidate>
            <label htmlFor="email">{t.workEmail}</label>
            <input
              id="email"
              type="email"
              autoComplete="username"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />

            <label htmlFor="password">{t.password}</label>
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
              {submitting ? t.loggingIn : t.logIn}
            </button>
          </form>

          <p className="muted small center">{t.forgotPassword}</p>
        </div>
      </main>
    </div>
  )
}
