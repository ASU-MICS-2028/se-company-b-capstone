import { createContext, useContext } from 'react'
import type { Session } from './session'

// A React "context" shares one value with every screen below it,
// much like providing a SessionCubit at the top of the Flutter app.

export type AuthState = {
  session: Session | null
  signIn: (loginId: string, password: string) => Promise<void>
  signOut: () => void
  /** Sets a password with a one-time staff code and signs in (#226). */
  acceptInvite: (code: string, password: string) => Promise<void>
}

export const AuthContext = createContext<AuthState | null>(null)

/** Use in any screen: `const { session, signOut } = useAuth()`. */
export function useAuth(): AuthState {
  const auth = useContext(AuthContext)
  if (!auth) throw new Error('useAuth must be used inside <AuthProvider>')
  return auth
}

/** Thrown by signIn when the account is a driver or mechanic. */
export class NotAdminError extends Error {}
