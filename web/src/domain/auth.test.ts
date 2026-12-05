import { describe, expect, it } from 'vitest'
import { isAdmin } from './auth'
import type { User } from './types'

const user = (role: User['role']): User => ({
  id: 1,
  full_name: 'Test User',
  email: 'test@example.com',
  phone: null,
  role,
})

describe('isAdmin', () => {
  it('lets admins in', () => {
    expect(isAdmin(user('admin'))).toBe(true)
  })

  it('keeps drivers out', () => {
    expect(isAdmin(user('driver'))).toBe(false)
  })

  // Your turn (learning task): add a test that a mechanic is kept out too.
})
