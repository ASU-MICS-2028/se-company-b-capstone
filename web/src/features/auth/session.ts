import type { User } from '../../domain/types'

// The signed-in admin, kept in sessionStorage: it survives a page reload
// but is cleared when the tab closes, which suits a shared desk computer.

export type Session = {
  token: string
  user: User
  expiresAt: number // milliseconds since 1970, like DateTime.millisecondsSinceEpoch
}

const KEY = 'autocare.admin.session'

export function saveSession(session: Session) {
  sessionStorage.setItem(KEY, JSON.stringify(session))
}

/** Returns the stored session, or null if there is none or it has expired. */
export function loadSession(now: number = Date.now()): Session | null {
  const raw = sessionStorage.getItem(KEY)
  if (!raw) return null
  try {
    const session = JSON.parse(raw) as Session
    if (session.expiresAt <= now) {
      clearSession()
      return null
    }
    return session
  } catch {
    clearSession()
    return null
  }
}

export function clearSession() {
  sessionStorage.removeItem(KEY)
}
