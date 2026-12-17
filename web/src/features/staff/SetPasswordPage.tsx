import { useState, type FormEvent } from 'react'
import { Navigate } from 'react-router'
import { checkStaffCode } from '../../api/auth'
import type { StaffRole } from '../../domain/types'
import { useAuth } from '../auth/authContext'
import { ToolIcon } from '../common/ToolIcon'
import { useT } from '../../i18n/i18nContext'
import { errorText } from '../../i18n/errors'

const MIN_PASSWORD = 8

/** #226: a new staff member enters their one-time code and chooses a password. */
export function SetPasswordPage() {
  const { session, acceptInvite } = useAuth()
  const t = useT()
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
      setError(errorText(t, err))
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
      setError(errorText(t, err))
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
        <h1>{t.setPasswordTitle}</h1>
        {error && (
          <p role="alert" className="error">
            {error}
          </p>
        )}
        {!who ? (
          <form onSubmit={check} noValidate>
            <p className="muted">{t.setPasswordIntro}</p>
            <div className="field">
              <label htmlFor="code">{t.signInCode}</label>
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
              {busy ? t.checking : t.continue}
              <ToolIcon name={busy ? 'gear' : 'right'} />
            </button>
          </form>
        ) : (
          <form onSubmit={accept} noValidate>
            <p>
              {t.welcomeJoining(who.full_name)} <strong>{t.roleLabels[who.role]}</strong>.
            </p>
            <div className="field">
              <label htmlFor="new-password">{t.newPassword}</label>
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
                {t.atLeast(MIN_PASSWORD)}
              </p>
            </div>
            <div className="field">
              <label htmlFor="again">{t.typeAgain}</label>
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
                  {t.passwordsDiffer}
                </p>
              )}
            </div>
            <button type="submit" disabled={!passwordReady || busy}>
              <ToolIcon name={busy ? 'gear' : 'key'} />
              {busy ? t.saving : t.setPasswordAndSignIn}
            </button>
          </form>
        )}
        </section>
      </main>
    </div>
  )
}
