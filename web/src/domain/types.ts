// The shapes of the JSON the API sends (docs/api/contract.md).
// In Dart these would be classes with fromJson. In TypeScript a `type` only
// describes the shape, so the parsed JSON can be used directly.

/** A string that can only be one of these three values, like a Dart enum. */
export type Role = 'driver' | 'mechanic' | 'admin'

export type User = {
  id: number
  full_name: string
  email: string | null // `string | null` is Dart's `String?`
  phone: string | null
  role: Role
}

export type LoginResponse = {
  access_token: string
  token_type: string
  expires_in: number // seconds
  user: User
}

// ---- Mechanic listings (admin) ----

export type AssessmentStatus = 'assessed' | 'pending' | 'self_reported' | 'suspended'
export type AvailabilityStatus = 'available' | 'busy' | 'unavailable' | 'unknown'

export type MechanicService = {
  category: string
  label: string
  verification: 'assessed' | 'self_reported' | 'pending'
  assessed_on: string | null // "YYYY-MM-DD"
}

export type Availability = {
  status: AvailabilityStatus // effective: reports older than 24 h become unknown
  reported_status: 'available' | 'busy' | 'unavailable' | null
  reported_at: string | null // ISO datetime, UTC
}

export type MechanicChange = {
  field: string
  old_value: string | null
  new_value: string | null
  actor_id: number | null
  changed_at: string
}

/** GET /admin/mechanics items and GET /admin/mechanics/{id}. */
export type AdminMechanic = {
  id: string
  name: string
  neighbourhood: string
  service_radius_km: number
  assessment_status: AssessmentStatus
  assessed_on: string | null
  assessor: string | null
  assessment_basis: string | null
  assessed_services: MechanicService[] // MechanicService[] is Dart's List<MechanicService>
  other_services: MechanicService[]
  availability: Availability
  contact: { mode: 'demo_dialog' | 'phone'; display_name: string; phone: string | null }
  is_demo: boolean
  published: boolean
  suspension_reason: string | null
  history: MechanicChange[]
}

/** The contract's paginated list shape. `Page<AdminMechanic>` works like Dart generics. */
export type Page<T> = {
  items: T[]
  page: number
  page_size: number
  total: number
}
