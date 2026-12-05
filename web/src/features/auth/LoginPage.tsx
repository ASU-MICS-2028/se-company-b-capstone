import { useState, type FormEvent } from 'react'
import { Navigate, useLocation } from 'react-router'
import { ApiError } from '../../api/client'
import { NotAdminError, useAuth } from './authContext'

function messageFor(err: unknown): string {
  if (err instanceof NotAdminError) return err.message
  if (err instanceof ApiError) {
    if (err.code === 'invalid_credentials') return 'That email, phone or password is not right. Please try again.'
    return err.message
  }
  return 'Something went wrong. Please try again.'
}

export function LoginPage() {
  const { session, signIn } = useAuth()
  const location = useLocation()
  // Each useState is one piece of screen state, like a field in a Cubit's state.
  const [loginId, setLoginId] = useState('')
  const [password, setPassword] = useState('')
  const [error, setError] = useState<string | null>(null)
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
      await signIn(loginId.trim(), password)
    } catch (err) {
      setError(messageFor(err))
      setSubmitting(false)
    }
  }

  return (
    <main className="login">
      <h1>AutoCare Admin</h1>
      <p className="muted">Sign in to review mechanic listings and assessments.</p>

      <form onSubmit={handleSubmit} noValidate>
        <label htmlFor="login">Email or phone</label>
        <input
          id="login"
          autoComplete="username"
          required
          value={loginId}
          onChange={(e) => setLoginId(e.target.value)}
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

        {error && (
          <p role="alert" className="error">
            {error}
          </p>
        )}

        <button type="submit" disabled={submitting || !loginId.trim() || !password}>
          {submitting ? 'Signing in…' : 'Sign in'}
        </button>
      </form>
    </main>
  )
}
