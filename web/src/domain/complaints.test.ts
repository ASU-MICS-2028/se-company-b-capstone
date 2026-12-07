import { expect, it } from 'vitest'
import { complaintRef, sortComplaints } from './complaints'
import type { Complaint } from './types'

const complaint = (id: number, status: Complaint['status'], created_at: string): Complaint => ({
  id,
  mechanic_id: 'M08',
  description: 'x',
  mechanic_response: null,
  status,
  created_at,
  resolved_at: null,
})

it('formats references like the Figma', () => {
  expect(complaintRef(4)).toBe('#C-004')
  expect(complaintRef(1234)).toBe('#C-1234')
})

it('lists open complaints first, then newest first', () => {
  const items = [
    complaint(1, 'dismissed', '2026-12-05T00:00:00Z'),
    complaint(2, 'open', '2026-11-20T00:00:00Z'),
    complaint(3, 'open', '2026-11-25T00:00:00Z'),
  ]
  expect(sortComplaints(items).map((c) => c.id)).toEqual([3, 2, 1])
})
