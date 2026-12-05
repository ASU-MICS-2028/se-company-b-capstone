import type { User } from './types'

// Business rules live here as plain functions: no React, no fetch,
// so they are easy to test (see auth.test.ts).

/** Only admins may use the web console (D-009). */
export function isAdmin(user: User): boolean {
  return user.role === 'admin'
}

export const NOT_ADMIN_MESSAGE =
  'This console is for AutoCare admins only. Drivers and mechanics, please use the AutoCare app.'
