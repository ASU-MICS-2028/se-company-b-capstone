import type { LoginResponse } from '../domain/types'
import { apiFetch } from './client'

/** POST /auth/login. `login` is an email or a phone number. */
export function login(loginId: string, password: string): Promise<LoginResponse> {
  return apiFetch<LoginResponse>('/auth/login', { method: 'POST', body: { login: loginId, password } })
}
