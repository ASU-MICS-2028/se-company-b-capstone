import type { Complaint, ComplaintStatus } from './types'

// Display rules for complaints (US-14). Tested in complaints.test.ts.

/** "#C-004" from id 4, matching the Figma (H3). */
export function complaintRef(id: number): string {
  return `#C-${String(id).padStart(3, '0')}`
}

export const COMPLAINT_STATUS_LABELS: Record<ComplaintStatus, string> = {
  open: 'Open',
  upheld: 'Upheld',
  dismissed: 'Dismissed',
}

/** Open complaints first, then newest first. */
export function sortComplaints(items: Complaint[]): Complaint[] {
  return [...items].sort((a, b) => {
    if ((a.status === 'open') !== (b.status === 'open')) return a.status === 'open' ? -1 : 1
    return b.created_at.localeCompare(a.created_at)
  })
}
