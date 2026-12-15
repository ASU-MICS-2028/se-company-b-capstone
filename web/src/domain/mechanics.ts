import type { AdminMechanic, AssessmentStatus, Availability } from './types'

// Display rules for the listings table. Plain functions, tested in mechanics.test.ts.

/** Same words as the Flutter AppTag, so admins and drivers see the same labels. */
export const ASSESSMENT_LABELS: Record<AssessmentStatus, string> = {
  assessed: 'Assessed by Nkenten',
  pending: 'Assessment pending',
  self_reported: 'Self-reported, not checked',
  suspended: 'Suspended',
}

/** A symbol goes with every status, so colour is never the only signal (NFR-04). */
export const ASSESSMENT_SYMBOLS: Record<AssessmentStatus, string> = {
  assessed: '✓',
  pending: '◷',
  self_reported: '○',
  suspended: '⊘',
}

/** "Kojo Auto Works" from the seed's "DEMO - Kojo Auto Works": the DEMO tag already says it (Figma H1). */
export function displayName(m: { name: string; is_demo: boolean }): string {
  return m.is_demo ? m.name.replace(/^DEMO\s*[-–]\s*/i, '') : m.name
}

/** "15 Nov 2026" from "2026-11-15". Dates are shown in Accra time. */
export function formatDate(isoDate: string | null): string {
  if (!isoDate) return '—'
  const [y, m, d] = isoDate.split('-').map(Number)
  return new Date(Date.UTC(y, m - 1, d)).toLocaleDateString('en-GB', {
    day: 'numeric',
    month: 'short',
    year: 'numeric',
    timeZone: 'UTC',
  })
}

/** "just now", "3 h ago", "2 days ago". */
export function timeAgo(isoDateTime: string, now: Date = new Date()): string {
  const minutes = Math.floor((now.getTime() - new Date(isoDateTime).getTime()) / 60_000)
  if (minutes < 1) return 'just now'
  if (minutes < 60) return `${minutes} min ago`
  const hours = Math.floor(minutes / 60)
  if (hours < 48) return `${hours} h ago`
  return `${Math.floor(hours / 24)} days ago`
}

const AVAILABILITY_WORDS = { available: 'Available', busy: 'Busy', unavailable: 'Unavailable' } as const

/**
 * "Available · reported 3 h ago", or "Availability unknown · last report 2 days ago".
 * Uses the effective status, so a stale report never shows as current (US-13).
 */
export function availabilityLabel(availability: Availability, now: Date = new Date()): string {
  const { status, reported_at } = availability // like Dart's record destructuring
  if (status === 'unknown') {
    return reported_at ? `Availability unknown · last report ${timeAgo(reported_at, now)}` : 'Availability unknown'
  }
  const words = AVAILABILITY_WORDS[status]
  return reported_at ? `${words} · reported ${timeAgo(reported_at, now)}` : words
}

/** One word for a table cell: "Available", "Busy", "Unavailable" or "Unknown". */
export function availabilityShort(availability: Availability): string {
  return availability.status === 'unknown' ? 'Unknown' : AVAILABILITY_WORDS[availability.status]
}

export type ListingState = 'live' | 'suspended' | 'hidden'

/** Whether drivers can find this listing. Suspended wins over unpublished. */
export function listingState(mechanic: Pick<AdminMechanic, 'published' | 'suspension_reason' | 'assessment_status'>): ListingState {
  if (mechanic.suspension_reason || mechanic.assessment_status === 'suspended') return 'suspended'
  if (!mechanic.published) return 'hidden'
  return 'live'
}

export const LISTING_LABELS: Record<ListingState, string> = {
  live: 'Live in search',
  suspended: 'Suspended',
  hidden: 'Not published',
}
