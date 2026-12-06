import { describe, expect, it } from 'vitest'
import { mechanic } from '../test/fixtures'
import {
  buildAssessment,
  canSave,
  describeChange,
  overallFrom,
  problemOf,
  reinstateInput,
  saveTitle,
  summarize,
  suspendInput,
  toDrafts,
  withVerification,
  type ServiceDraft,
} from './assessment'

const NOW = new Date('2026-12-06T10:00:00Z')

const draft = (overrides: Partial<ServiceDraft> = {}): ServiceDraft => ({
  category: 'brake_service',
  label: 'Brake service',
  verification: 'self_reported',
  assessor: '',
  assessedOn: '',
  basis: '',
  ...overrides,
})

describe('problemOf', () => {
  it('needs assessor and date only when Assessed', () => {
    expect(problemOf(draft({ verification: 'pending' }), NOW)).toBeNull()
    expect(problemOf(draft({ verification: 'assessed', assessedOn: '2026-12-01' }), NOW)).toBe('missing')
    expect(problemOf(draft({ verification: 'assessed', assessor: '  ', assessedOn: '2026-12-01' }), NOW)).toBe(
      'missing',
    )
    expect(problemOf(draft({ verification: 'assessed', assessor: 'Efua' }), NOW)).toBe('missing')
    expect(problemOf(draft({ verification: 'assessed', assessor: 'Efua', assessedOn: '2026-12-06' }), NOW)).toBeNull()
  })

  it('rejects a date after today', () => {
    expect(problemOf(draft({ verification: 'assessed', assessor: 'Efua', assessedOn: '2026-12-07' }), NOW)).toBe(
      'future',
    )
  })
})

it('switching to Assessed pre-fills today but not the assessor', () => {
  const next = withVerification(draft(), 'assessed', NOW)
  expect(next).toMatchObject({ verification: 'assessed', assessedOn: '2026-12-06', assessor: '' })
})

it('Save needs a change and every service valid', () => {
  const original = [draft()]
  expect(canSave(original, original, NOW)).toBe(false)
  const invalid = [withVerification(draft(), 'assessed', NOW)]
  expect(canSave(original, invalid, NOW)).toBe(false)
  expect(canSave(original, [{ ...invalid[0], assessor: 'Efua' }], NOW)).toBe(true)
})

describe('overallFrom', () => {
  it('any assessed service makes the listing assessed, from the latest assessment', () => {
    const drafts = [
      draft({ category: 'a', verification: 'assessed', assessor: 'Old', assessedOn: '2026-11-01' }),
      draft({ category: 'b', verification: 'assessed', assessor: 'Efua', assessedOn: '2026-12-01' }),
    ]
    expect(overallFrom(drafts)).toMatchObject({ status: 'assessed', latest: { assessor: 'Efua' } })
  })

  it('otherwise pending, then self-reported', () => {
    expect(overallFrom([draft({ verification: 'pending' }), draft()]).status).toBe('pending')
    expect(overallFrom([draft()]).status).toBe('self_reported')
  })
})

describe('buildAssessment', () => {
  it('sends only changed services and the overall status they give', () => {
    const m = mechanic() // brake assessed, diagnostics self-reported
    const original = toDrafts(m)
    const drafts = original.map((d) =>
      d.category === 'diagnostics'
        ? { ...d, verification: 'assessed' as const, assessor: 'Efua Owusu', assessedOn: '2026-12-05', basis: ' Fixed a fault ' }
        : d,
    )
    expect(buildAssessment(m, original, drafts)).toEqual({
      assessment_status: 'assessed',
      assessor: 'Efua Owusu',
      assessed_on: '2026-12-05',
      assessment_basis: 'Fixed a fault',
      services: [
        {
          category: 'diagnostics',
          verification: 'assessed',
          assessor: 'Efua Owusu',
          assessed_on: '2026-12-05',
          basis: 'Fixed a fault',
        },
      ],
    })
  })

  it('keeps a suspended listing suspended', () => {
    const m = mechanic({ assessment_status: 'suspended', suspension_reason: 'Complaint under review' })
    const original = toDrafts(m)
    const drafts = original.map((d) => ({ ...d, verification: 'pending' as const }))
    expect(buildAssessment(m, original, drafts)).toMatchObject({
      assessment_status: 'suspended',
      suspension_reason: 'Complaint under review',
    })
  })
})

it('suspend needs the trimmed reason; reinstating restores the services status', () => {
  expect(suspendInput('  Complaint #C-005  ')).toEqual({
    assessment_status: 'suspended',
    suspension_reason: 'Complaint #C-005',
  })
  const m = mechanic({ assessment_status: 'suspended', suspension_reason: 'x' })
  expect(reinstateInput(m)).toMatchObject({ assessment_status: 'assessed', assessed_on: '2026-11-15' })
})

describe('describeChange', () => {
  const labels = { battery_electrical: 'Battery and electrical' }
  const change = (field: string, old_value: string | null, new_value: string | null) => ({
    field,
    old_value,
    new_value,
    actor_id: 1,
    changed_at: '2026-11-28T08:00:00Z',
  })

  it('reads like a sentence', () => {
    expect(describeChange(change('services.battery_electrical.verification', 'pending', 'assessed'), labels)).toBe(
      'Battery and electrical: Pending → Assessed',
    )
    expect(describeChange(change('assessment_status', 'pending', 'assessed'), labels)).toBe(
      'Status: Assessment pending → Assessed by Nkenten',
    )
    expect(describeChange(change('suspension_reason', null, 'Complaint upheld'), labels)).toBe(
      'Suspended: Complaint upheld',
    )
    expect(describeChange(change('published', 'false', 'true'), labels)).toBe('Shown in search again')
  })
})

it('the Save confirm summarises each change', () => {
  const assessed = draft({ verification: 'assessed', assessor: ' Efua Owusu ', assessedOn: '2026-12-06' })
  expect(summarize(assessed)).toBe('Brake service: Assessed by Efua Owusu, 6 Dec 2026')
  expect(summarize(draft({ verification: 'pending' }))).toBe('Brake service: Pending')
  expect(saveTitle([assessed])).toBe('Mark Brake service as Assessed?')
  expect(saveTitle([assessed, draft()])).toBe('Save 2 changes?')
})
