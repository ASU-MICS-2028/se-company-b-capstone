import { describe, expect, it } from 'vitest'
import { availabilityLabel, formatDate, listingState, timeAgo } from './mechanics'

const now = new Date('2026-11-23T09:00:00Z')

describe('formatDate', () => {
  it('formats an ISO date for people', () => {
    expect(formatDate('2026-11-15')).toBe('15 Nov 2026')
  })

  it('shows a dash when there is no date', () => {
    expect(formatDate(null)).toBe('—')
  })
})

describe('timeAgo', () => {
  it.each([
    ['2026-11-23T08:59:30Z', 'just now'],
    ['2026-11-23T08:15:00Z', '45 min ago'],
    ['2026-11-23T06:00:00Z', '3 h ago'],
    ['2026-11-20T09:00:00Z', '3 days ago'],
  ])('%s → %s', (reportedAt, expected) => {
    expect(timeAgo(reportedAt, now)).toBe(expected)
  })
})

describe('availabilityLabel', () => {
  it('shows a current report with its age', () => {
    expect(
      availabilityLabel({ status: 'available', reported_status: 'available', reported_at: '2026-11-23T06:00:00Z' }, now),
    ).toBe('Available · reported 3 h ago')
  })

  it('never shows a stale report as current', () => {
    expect(
      availabilityLabel({ status: 'unknown', reported_status: 'available', reported_at: '2026-11-20T09:00:00Z' }, now),
    ).toBe('Availability unknown · last report 3 days ago')
  })

  it('handles a mechanic who never reported', () => {
    expect(availabilityLabel({ status: 'unknown', reported_status: null, reported_at: null }, now)).toBe(
      'Availability unknown',
    )
  })
})

describe('listingState', () => {
  it('is live when published and not suspended', () => {
    expect(listingState({ published: true, suspension_reason: null, assessment_status: 'assessed' })).toBe('live')
  })

  it('is hidden when unpublished', () => {
    expect(listingState({ published: false, suspension_reason: null, assessment_status: 'pending' })).toBe('hidden')
  })

  it('is suspended when there is a suspension reason, even if published', () => {
    expect(listingState({ published: true, suspension_reason: 'Complaint upheld', assessment_status: 'assessed' })).toBe(
      'suspended',
    )
  })
})
