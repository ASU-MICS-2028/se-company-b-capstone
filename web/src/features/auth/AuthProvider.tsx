import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'
import { acceptStaffCode, login, me } from '../../api/auth'
import { setUnauthorizedHandler } from '../../api/client'
import { isAdmin, NOT_ADMIN_MESSAGE } from '../../domain/auth'
import { AuthContext, NotAdminError } from './authContext'
import type { LoginResponse } from '../../domain/types'
import { clearSession, loadSession, saveSession, type Session } from './session'

export function AuthProvider({ children }: { children: ReactNode }) {
  // useState(() => ...) runs once at start-up: restore a session after a reload.
  const [session, setSession] = useState<Session | null>(() => loadSession())

  const signOut = useCallback(() => {
    clearSession()
    setSession(null)
  }, [])

  const start = useCallback((res: LoginResponse) => {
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

  const signIn = useCallback(
    async (loginId: string, password: string) => start(await login(loginId, password)),
    [start],
  )

  const acceptInvite = useCallback(
    async (code: string, password: string) => start(await acceptStaffCode(code, password)),
    [start],
  )

  // Role changes apply at once on the server (#226), so check who we are on every load:
  // a stale role in sessionStorage would show the wrong pages.
  const token = session?.token
  useEffect(() => {
    if (!token) return
    let cancelled = false
    me(token).then(
      (user) => {
        if (cancelled || !user?.role) return // not a user (e.g. an older server): keep the session
        if (!isAdmin(user) || user.staff_role === null) {
          signOut()
          return
        }
        setSession((s) => {
          if (!s || s.token !== token) return s
          const next = { ...s, user }
          saveSession(next)
          return next
        })
      },
      () => {}, // a 401 signs out via the handler below; other errors keep the session
    )
    return () => {
      cancelled = true
    }
  }, [token, signOut])

  // An expired token anywhere in the app (any 401) signs the admin out.
  useEffect(() => {
    setUnauthorizedHandler(signOut)
    return () => setUnauthorizedHandler(null)
  }, [signOut])

  const value = useMemo(
    () => ({ session, signIn, signOut, acceptInvite }),
    [session, signIn, signOut, acceptInvite],
  )
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>
}
