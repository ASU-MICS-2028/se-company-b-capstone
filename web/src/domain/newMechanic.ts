import type { NewMechanicInput } from './types'

// Rules for the "Add a mechanic" form (Figma H6, #162). Tested in newMechanic.test.ts.

export type NewMechanicDraft = {
  name: string
  ownerName: string
  ownerPhone: string // local Ghana number as typed, e.g. "024 123 4567"
  neighbourhood: string
  radiusKm: string
  services: string[]
  references: string
}

export const EMPTY_DRAFT: NewMechanicDraft = {
  name: '',
  ownerName: '',
  ownerPhone: '',
  neighbourhood: '',
  radiusKm: '',
  services: [],
  references: '',
}

export const MAX_RADIUS_KM = 50

/** "024 123 4567", "24 123 4567" or "+233 24 123 4567" → "+233241234567" (D-003, D-004). Null if not a Ghana mobile. */
export function ghanaPhone(value: string): string | null {
  let digits = value.replace(/[\s\-().]/g, '')
  if (digits.startsWith('+233')) digits = digits.slice(4)
  else if (digits.startsWith('00233')) digits = digits.slice(5)
  if (digits.startsWith('0')) digits = digits.slice(1)
  return /^\d{9}$/.test(digits) ? `+233${digits}` : null
}

/** "+233 24 123 4567" from "+233241234567", for reading a number aloud. */
export function showPhone(e164: string): string {
  const m = /^\+233(\d{2})(\d{3})(\d{4})$/.exec(e164)
  return m ? `+233 ${m[1]} ${m[2]} ${m[3]}` : e164
}

export type DraftErrors = Partial<Record<'ownerPhone' | 'radiusKm' | 'services', string>>

/** Messages for fields that are filled in but wrong. Empty required fields only disable the button. */
export function draftErrors(d: NewMechanicDraft): DraftErrors {
  const errors: DraftErrors = {}
  if (d.ownerPhone.trim() && !ghanaPhone(d.ownerPhone)) {
    errors.ownerPhone = 'Enter a Ghana mobile number, e.g. 024 123 4567.'
  }
  if (d.radiusKm.trim()) {
    const km = Number(d.radiusKm)
    if (!Number.isFinite(km) || km < 1 || km > MAX_RADIUS_KM) errors.radiusKm = `Enter a distance from 1 to ${MAX_RADIUS_KM} km.`
  }
  return errors
}

/** The "Create listing" button stays disabled until everything required is filled and valid. */
export function canCreate(d: NewMechanicDraft): boolean {
  const filled = d.name.trim() && d.ownerName.trim() && d.ownerPhone.trim() && d.neighbourhood && d.radiusKm.trim()
  return Boolean(filled) && d.services.length > 0 && Object.keys(draftErrors(d)).length === 0
}

export function toInput(d: NewMechanicDraft): NewMechanicInput {
  return {
    name: d.name.trim(),
    owner_name: d.ownerName.trim(),
    owner_phone: ghanaPhone(d.ownerPhone) ?? '',
    neighbourhood: d.neighbourhood,
    service_radius_km: Number(d.radiusKm),
    services: d.services,
    references: d.references.trim() || null,
  }
}
