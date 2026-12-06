import { ASSESSMENT_LABELS, formatDate } from './mechanics'
import type {
  AdminMechanic,
  AssessmentInput,
  AssessmentStatus,
  MechanicChange,
  MechanicService,
  Verification,
} from './types'

// Rules for the assessment editor (US-12). Plain functions, tested in assessment.test.ts.

/** One service as the admin is editing it. Dates are "YYYY-MM-DD"; '' means empty. */
export type ServiceDraft = {
  category: string
  label: string
  verification: Verification
  assessor: string
  assessedOn: string
  basis: string
}

export const VERIFICATION_LABELS: Record<Verification, string> = {
  assessed: 'Assessed',
  pending: 'Pending',
  self_reported: 'Self-reported',
}

/** Today in Accra (UTC all year), as "YYYY-MM-DD". */
export function today(now: Date = new Date()): string {
  return now.toISOString().slice(0, 10)
}

export function servicesOf(m: AdminMechanic): MechanicService[] {
  return [...m.assessed_services, ...m.other_services]
}

/** Start the editor from what is saved. Until #157 returns them per service, an assessed
 * service borrows the listing's assessor and basis. */
export function toDrafts(m: AdminMechanic): ServiceDraft[] {
  return servicesOf(m).map((s) => {
    const assessed = s.verification === 'assessed'
    return {
      category: s.category,
      label: s.label,
      verification: s.verification,
      assessor: s.assessor ?? (assessed ? (m.assessor ?? '') : ''),
      assessedOn: s.assessed_on ?? '',
      basis: s.basis ?? (assessed ? (m.assessment_basis ?? '') : ''),
    }
  })
}

/** Switching a service to Assessed pre-fills today's date (Figma H2); the assessor stays empty. */
export function withVerification(d: ServiceDraft, verification: Verification, now = new Date()): ServiceDraft {
  if (verification !== 'assessed') return { ...d, verification }
  return { ...d, verification, assessedOn: d.assessedOn || today(now) }
}

export type DraftProblem = 'missing' | 'future'

export const PROBLEM_TEXT: Record<DraftProblem, string> = {
  missing: 'Assessor and date are required to mark a service Assessed.',
  future: "The assessment date can't be in the future.",
}

export function problemOf(d: ServiceDraft, now = new Date()): DraftProblem | null {
  if (d.verification !== 'assessed') return null
  if (!d.assessor.trim() || !d.assessedOn) return 'missing'
  if (d.assessedOn > today(now)) return 'future'
  return null
}

function same(a: ServiceDraft, b: ServiceDraft): boolean {
  return (
    a.verification === b.verification &&
    a.assessor.trim() === b.assessor.trim() &&
    a.assessedOn === b.assessedOn &&
    a.basis.trim() === b.basis.trim()
  )
}

export function changedDrafts(original: ServiceDraft[], drafts: ServiceDraft[]): ServiceDraft[] {
  return drafts.filter((d, i) => !same(d, original[i]))
}

/** Save stays disabled until something changed and every service is valid (Elise's rule). */
export function canSave(original: ServiceDraft[], drafts: ServiceDraft[], now = new Date()): boolean {
  return changedDrafts(original, drafts).length > 0 && drafts.every((d) => problemOf(d, now) === null)
}

/** The listing's overall status follows its services (Figma H2s): any assessed service makes
 * it "Assessed by Nkenten", using the most recent assessment's who, when and basis. */
export function overallFrom(drafts: ServiceDraft[]): {
  status: Exclude<AssessmentStatus, 'suspended'>
  latest: ServiceDraft | null
} {
  const assessed = drafts
    .filter((d) => d.verification === 'assessed')
    .sort((a, b) => b.assessedOn.localeCompare(a.assessedOn))
  if (assessed.length) return { status: 'assessed', latest: assessed[0] }
  if (drafts.some((d) => d.verification === 'pending')) return { status: 'pending', latest: null }
  return { status: 'self_reported', latest: null }
}

function overallInput(drafts: ServiceDraft[]): AssessmentInput {
  const { status, latest } = overallFrom(drafts)
  if (!latest) return { assessment_status: status }
  return {
    assessment_status: status,
    assessor: latest.assessor.trim(),
    assessed_on: latest.assessedOn,
    assessment_basis: latest.basis.trim() || null,
  }
}

/** The PUT body for "Save assessment": only changed services; a suspended listing stays suspended. */
export function buildAssessment(m: AdminMechanic, original: ServiceDraft[], drafts: ServiceDraft[]): AssessmentInput {
  const services = changedDrafts(original, drafts).map((d) => {
    const assessed = d.verification === 'assessed'
    return {
      category: d.category,
      verification: d.verification,
      assessor: assessed ? d.assessor.trim() : null,
      assessed_on: assessed ? d.assessedOn : null,
      basis: assessed ? d.basis.trim() || null : null,
    }
  })
  const overall: AssessmentInput = isSuspended(m)
    ? { assessment_status: 'suspended', suspension_reason: m.suspension_reason }
    : overallInput(drafts)
  return { ...overall, services }
}

/** One line per change for the Save confirm: "Battery and electrical: Assessed by Efua Owusu, 6 Dec 2026". */
export function summarize(d: ServiceDraft): string {
  if (d.verification !== 'assessed') return `${d.label}: ${VERIFICATION_LABELS[d.verification]}`
  return `${d.label}: Assessed by ${d.assessor.trim()}, ${formatDate(d.assessedOn)}`
}

/** "Mark Battery and electrical as Assessed?" for one change, otherwise "Save 2 changes?". */
export function saveTitle(changed: ServiceDraft[]): string {
  if (changed.length === 1) return `Mark ${changed[0].label} as ${VERIFICATION_LABELS[changed[0].verification]}?`
  return `Save ${changed.length} changes?`
}

export function suspendInput(reason: string): AssessmentInput {
  return { assessment_status: 'suspended', suspension_reason: reason.trim() }
}

/** Lifting a suspension restores the status its services give it. */
export function reinstateInput(m: AdminMechanic): AssessmentInput {
  return overallInput(toDrafts(m))
}

export function isSuspended(m: Pick<AdminMechanic, 'assessment_status'>): boolean {
  return m.assessment_status === 'suspended'
}

// ---- Change history ----

const words = (value: string | null, labels: Record<string, string> = VERIFICATION_LABELS): string =>
  value === null || value === '' ? 'none' : (labels[value] ?? value)

/** "Battery and electrical: Pending → Assessed" from "services.battery_electrical.verification". */
export function describeChange(change: MechanicChange, labels: Record<string, string>): string {
  const parts = change.field.split('.')
  if (parts[0] === 'services' && parts.length === 3) {
    const service = labels[parts[1]] ?? parts[1]
    const what = parts[2] === 'verification' ? '' : ` ${parts[2].replace(/_/g, ' ')}`
    return `${service}${what}: ${words(change.old_value)} → ${words(change.new_value)}`
  }
  if (change.field === 'assessment_status') {
    return `Status: ${words(change.old_value, ASSESSMENT_LABELS)} → ${words(change.new_value, ASSESSMENT_LABELS)}`
  }
  if (change.field === 'published') return change.new_value === 'true' ? 'Shown in search again' : 'Hidden from search'
  if (change.field === 'suspension_reason') {
    return change.new_value ? `Suspended: ${change.new_value}` : 'Suspension lifted'
  }
  const field = change.field.replace(/_/g, ' ')
  return `${field[0].toUpperCase()}${field.slice(1)}: ${words(change.old_value)} → ${words(change.new_value)}`
}

/** Newest first, as the API sends them. */
export function historyLabels(m: AdminMechanic): Record<string, string> {
  return Object.fromEntries(servicesOf(m).map((s) => [s.category, s.label]))
}
