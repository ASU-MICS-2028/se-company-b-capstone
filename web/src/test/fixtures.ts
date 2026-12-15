import type { AdminMechanic, Page } from '../domain/types'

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
