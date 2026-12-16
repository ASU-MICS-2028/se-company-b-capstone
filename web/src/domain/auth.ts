import type { User } from './types'

// Business rules live here as plain functions: no React, no fetch,
// so they are easy to test (see auth.test.ts).

/** Only admins may use the web console (D-009). */
export function isAdmin(user: User): boolean {
  return user.role === 'admin'
}

export const NOT_ADMIN_MESSAGE =
  'This console is for AutoCare admins only. Drivers and mechanics, please use the AutoCare app.'

export const WRONG_DETAILS = "That email and password don't match a staff account. Check both and try again."

/** A simple shape check, so "Log in" stays disabled until the email looks complete (Elise's rule). */
export function looksLikeEmail(value: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.trim())
}
