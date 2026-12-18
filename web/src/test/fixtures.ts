import type { AdminMechanic, Page, Usage } from '../domain/types'

/** The contract's example listing (docs/api/contract.md), with overrides. */
export function mechanic(overrides: Partial<AdminMechanic> = {}): AdminMechanic {
  return {
    id: 'M01',
    name: 'DEMO - Kojo Auto Works',
    neighbourhood: 'Osu',
    service_radius_km: 10,
    assessment_status: 'assessed',
    assessed_on: '2026-11-15',
    assessor: 'Nkenten demo assessor (fictional)',
    assessment_basis: 'Fictional sprint fixture. Service-specific practical assessment.',
    assessed_services: [
      {
        category: 'brake_service',
        label: 'Brake service',
        verification: 'assessed',
        assessed_on: '2026-11-15',
        assessor: 'Nkenten demo assessor (fictional)',
        basis: null,
      },
    ],
    other_services: [
      {
        category: 'diagnostics',
        label: 'Diagnostics',
        verification: 'self_reported',
        assessed_on: null,
        assessor: null,
        basis: null,
      },
    ],
    availability: { status: 'available', reported_status: 'available', reported_at: '2026-11-23T06:00:00Z' },
    contact: { mode: 'demo_dialog', display_name: 'DEMO - Kojo Auto Works', phone: null },
    is_demo: true,
    published: true,
    suspension_reason: null,
    history: [],
    ...overrides, // like copyWith in Dart
  }
}

export function page<T>(items: T[], total = items.length, pageNumber = 1): Page<T> {
  return { items, page: pageNumber, page_size: 20, total }
}

export const json = (status: number, body: unknown) =>
  Promise.resolve({ ok: status < 300, status, json: () => Promise.resolve(body) } as Response)

/** GET /admin/usage (#226): small numbers come back as null ("fewer than 5"). */
export function usage(overrides: Partial<Usage> = {}): Usage {
  return {
    generated_at: '2026-12-15T10:00:00Z',
    min_count: 5,
    drivers: 12,
    new_drivers_7d: null,
    vehicles: 9,
    vehicles_by_model: [
      { label: 'Toyota Corolla', count: 6 },
      { label: 'Honda CR-V', count: null },
    ],
    services_logged: 0,
    services_logged_7d: 0,
    weekly: [
      { week_start: '2026-12-07', sign_ups: 7, services_logged: 0 },
      { week_start: '2026-12-14', sign_ups: null, services_logged: 0 },
    ],
    period_start: '2026-12-07',
    period_sign_ups: 7,
    period_services_logged: 0,
    listings: 10,
    listings_by_status: [
      { label: 'assessed', count: 4 },
      { label: 'pending', count: 3 },
      { label: 'self_reported', count: 2 },
      { label: 'suspended', count: 1 },
    ],
    published: 9,
    available_now: 3,
    job_requests_by_status: [
      { label: 'pending', count: 20 },
      { label: 'accepted', count: 0 },
      { label: 'declined', count: 0 },
    ],
    complaints_by_status: [
      { label: 'open', count: 2 },
      { label: 'dismissed', count: 0 },
      { label: 'upheld', count: 0 },
    ],
    ...overrides,
  }
}
