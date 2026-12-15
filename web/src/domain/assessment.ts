import { en, type Messages } from '../i18n/en'
import { formatDate } from './mechanics'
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

/** Today in Accra (UTC all year), as "YYYY-MM-DD". */
export function today(now: Date = new Date()): string {
  return now.toISOString().slice(0, 10)
}

/** A service's name: French names the known categories; otherwise the server's label. */
export function serviceName(t: Messages, category: string, label: string): string {
  return t.categoryNames[category] ?? label
}

/** The message for a draft problem, in the current language. */
export function problemText(problem: DraftProblem, t: Messages = en): string {
  return problem === 'missing' ? t.problemMissing : t.problemFuture
}

export function servicesOf(m: AdminMechanic): MechanicService[] {
  return [...m.assessed_services, ...m.other_services]
}

/** Start the editor from what is saved. Each service keeps its own assessor and basis (#184);
 * nothing is borrowed from the listing, so saving one service never rewrites another's (#160 review). */
export function toDrafts(m: AdminMechanic): ServiceDraft[] {
  return servicesOf(m).map((s) => ({
    category: s.category,
    label: s.label,
    verification: s.verification,
    assessor: s.assessor ?? '',
    assessedOn: s.assessed_on ?? '',
    basis: s.basis ?? '',
  }))
}

/** Switching a service to Assessed pre-fills today's date (Figma H2); the assessor stays empty. */
export function withVerification(d: ServiceDraft, verification: Verification, now = new Date()): ServiceDraft {
  if (verification !== 'assessed') return { ...d, verification }
  return { ...d, verification, assessedOn: d.assessedOn || today(now) }
}

export type DraftProblem = 'missing' | 'future'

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

/** Save stays disabled until something changed and every changed service is valid (Elise's rule).
 * Services the admin didn't touch are left as they are, so old data can't block a save. */
export function canSave(original: ServiceDraft[], drafts: ServiceDraft[], now = new Date()): boolean {
  const changed = changedDrafts(original, drafts)
  return changed.length > 0 && changed.every((d) => problemOf(d, now) === null)
}

/** The listing's overall status follows its services (Figma H2s): any assessed service makes
 * it "Assessed by Nkenten", using the most recent assessment's who, when and basis. */
export function overallFrom(drafts: ServiceDraft[]): {
  status: Exclude<AssessmentStatus, 'suspended'>
  latest: ServiceDraft | null
} {
  const assessed = drafts.filter((d) => d.verification === 'assessed')
  if (assessed.length) {
    // The most recent assessment that says who and when (older records may lack an assessor).
    const latest = assessed
      .filter((d) => d.assessor.trim() && d.assessedOn)
      .sort((a, b) => b.assessedOn.localeCompare(a.assessedOn))[0]
    return { status: 'assessed', latest: latest ?? null }
  }
  if (drafts.some((d) => d.verification === 'pending')) return { status: 'pending', latest: null }
  return { status: 'self_reported', latest: null }
}

function overallInput(m: AdminMechanic, drafts: ServiceDraft[]): AssessmentInput {
  const { status, latest } = overallFrom(drafts)
  // No longer assessed: clear the old who/when/basis, so the driver profile doesn't still
  // say "Assessed 15 Nov" (#160 review, point 2). The API keeps any field that is left out.
  if (status !== 'assessed') {
    return { assessment_status: status, assessor: null, assessed_on: null, assessment_basis: null }
  }
  // Assessed, but no service says who (older records): keep the listing's own stored values.
  // The API needs an assessor and date whenever the status is assessed.
  if (!latest) {
    return {
      assessment_status: status,
      assessor: m.assessor,
      assessed_on: m.assessed_on,
      assessment_basis: m.assessment_basis,
    }
  }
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
    : overallInput(m, drafts)
  return { ...overall, services }
}

/** One line per change for the Save confirm: "Battery and electrical: Assessed by Efua Owusu, 6 Dec 2026". */
export function summarize(d: ServiceDraft, t: Messages = en): string {
  const name = serviceName(t, d.category, d.label)
  if (d.verification !== 'assessed') return t.summaryOther(name, t.verificationLabels[d.verification])
  return t.summaryAssessed(name, d.assessor.trim(), formatDate(d.assessedOn, t))
}

/** "Mark Battery and electrical as Assessed?" for one change, otherwise "Save 2 changes?". */
export function saveTitle(changed: ServiceDraft[], t: Messages = en): string {
  if (changed.length === 1) {
    const [d] = changed
    return t.saveTitleOne(serviceName(t, d.category, d.label), t.verificationLabels[d.verification])
  }
  return t.saveTitleMany(changed.length)
}

export function suspendInput(reason: string): AssessmentInput {
  return { assessment_status: 'suspended', suspension_reason: reason.trim() }
}

/** Lifting a suspension restores the status its services give it. */
export function reinstateInput(m: AdminMechanic): AssessmentInput {
  return overallInput(m, toDrafts(m))
}

export function isSuspended(m: Pick<AdminMechanic, 'assessment_status'>): boolean {
  return m.assessment_status === 'suspended'
}

// ---- Change history ----

const fieldName = (t: Messages, field: string): string => t.fieldNames[field] ?? field.replace(/_/g, ' ')

/** "Battery and electrical: Pending → Assessed" from "services.battery_electrical.verification". */
export function describeChange(change: MechanicChange, labels: Record<string, string>, t: Messages = en): string {
  const words = (value: string | null, names: Record<string, string> = t.verificationLabels): string =>
    value === null || value === '' ? t.none : (names[value] ?? value)
  const parts = change.field.split('.')
  if (parts[0] === 'services' && parts.length === 3) {
    const service = serviceName(t, parts[1], labels[parts[1]] ?? parts[1])
    const what = parts[2] === 'verification' ? service : t.serviceField(service, fieldName(t, parts[2]))
    return t.historyChange(what, words(change.old_value), words(change.new_value))
  }
  if (change.field === 'assessment_status') {
    return t.historyStatus(words(change.old_value, t.assessmentLabels), words(change.new_value, t.assessmentLabels))
  }
  if (change.field === 'published') return change.new_value === 'true' ? t.shownAgain : t.hiddenFromSearch
  if (change.field === 'suspension_reason') {
    return change.new_value ? t.suspendedWith(change.new_value) : t.suspensionLifted
  }
  const field = fieldName(t, change.field)
  return t.historyChange(`${field[0].toUpperCase()}${field.slice(1)}`, words(change.old_value), words(change.new_value))
}

/** Newest first, as the API sends them. */
export function historyLabels(m: AdminMechanic): Record<string, string> {
  return Object.fromEntries(servicesOf(m).map((s) => [s.category, s.label]))
}
