import type { LoginResponse, StaffRole, User } from '../domain/types'
import { apiFetch } from './client'

/** POST /auth/login. `login` is an email or a phone number. */
export function login(loginId: string, password: string): Promise<LoginResponse> {
  return apiFetch<LoginResponse>('/auth/login', { method: 'POST', body: { login: loginId, password } })
}

/** POST /auth/staff-invites/check: who a one-time staff code belongs to (#226). */
export function checkStaffCode(code: string): Promise<{ full_name: string; email: string | null; role: StaffRole }> {
  return apiFetch('/auth/staff-invites/check', { method: 'POST', body: { code } })
}

/** POST /auth/staff-invites/accept: set a password with the code and sign in. */
export function acceptStaffCode(code: string, password: string): Promise<LoginResponse> {
  return apiFetch<LoginResponse>('/auth/staff-invites/accept', { method: 'POST', body: { code, password } })
}

/** GET /auth/me: who is signed in, with their current staff role (#226). */
export function me(token: string): Promise<User> {
  return apiFetch<User>('/auth/me', { token })
}
