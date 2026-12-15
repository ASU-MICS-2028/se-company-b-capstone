import { afterEach, describe, expect, it } from 'vitest'
import { clearSession, loadSession, saveSession, type Session } from './session'

const session: Session = {
  token: 't',
  user: { id: 9, full_name: 'Admin', email: 'admin@example.com', phone: null, role: 'admin' },
  expiresAt: 2_000,
}

afterEach(clearSession)

describe('session storage', () => {
  it('returns a saved session before it expires', () => {
    saveSession(session)
    expect(loadSession(1_000)).toEqual(session)
  })

  it('drops an expired session', () => {
    saveSession(session)
    expect(loadSession(2_000)).toBeNull()
    expect(sessionStorage.length).toBe(0)
  })
})
