import type { StaffRole, User } from './types'

// What each staff role can do in the console (#226). The API checks the same rules, so
// these only decide what to show; hiding a button is never the only protection.

/** Admins from before #226 have no staff_role and count as Owners, as on the server. */
export function staffRole(user: User | null | undefined): StaffRole | null {
  if (!user || user.role !== 'admin') return null
  return user.staff_role ?? 'owner'
}

/** Owner and Reviewer can change listings, availability and complaints. */
export function canChange(user: User | null | undefined): boolean {
  const role = staffRole(user)
  return role === 'owner' || role === 'reviewer'
}

/** Only Owners manage staff and see the Users page. */
export function isOwner(user: User | null | undefined): boolean {
  return staffRole(user) === 'owner'
}

export const ROLE_LABEL: Record<StaffRole, string> = { owner: 'Owner', reviewer: 'Reviewer', viewer: 'Viewer' }

export const ROLE_HELP: Record<StaffRole, string> = {
  owner: 'Everything, including adding and removing staff and the Users page.',
  reviewer: 'Assess and suspend listings, add mechanics and handle complaints.',
  viewer: 'Look only: listings, complaints, Overview and Usage. No changes.',
}

export const VIEW_ONLY = 'You have view-only access. Ask an Owner if you need to make changes.'

/** "fewer than 5" for a withheld count (null), the number otherwise. */
export function showCount(n: number | null, min = 5): string {
  return n === null ? `fewer than ${min}` : n.toLocaleString('en-GB')
}
