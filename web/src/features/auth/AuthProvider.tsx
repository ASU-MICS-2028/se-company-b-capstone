import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'
import { login } from '../../api/auth'
import { setUnauthorizedHandler } from '../../api/client'
import { isAdmin, NOT_ADMIN_MESSAGE } from '../../domain/auth'
import { AuthContext, NotAdminError } from './authContext'
import { clearSession, loadSession, saveSession, type Session } from './session'

export function AuthProvider({ children }: { children: ReactNode }) {
  // useState(() => ...) runs once at start-up: restore a session after a reload.
  const [session, setSession] = useState<Session | null>(() => loadSession())

  const signOut = useCallback(() => {
    clearSession()
    setSession(null)
  }, [])

  const signIn = useCallback(async (loginId: string, password: string) => {
    const res = await login(loginId, password)
    // Never store a driver's or mechanic's token in the admin console.
    if (!isAdmin(res.user)) throw new NotAdminError(NOT_ADMIN_MESSAGE)
    const next: Session = {
      token: res.access_token,
      user: res.user,
      expiresAt: Date.now() + res.expires_in * 1000,
    }
    saveSession(next)
    setSession(next)
  }, [])

  // An expired token anywhere in the app (any 401) signs the admin out.
  useEffect(() => {
    setUnauthorizedHandler(signOut)
    return () => setUnauthorizedHandler(null)
  }, [signOut])

  const value = useMemo(() => ({ session, signIn, signOut }), [session, signIn, signOut])
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}
