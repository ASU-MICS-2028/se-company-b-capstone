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
  staff_role?: StaffRole | null // console role for admins (#226); null for drivers and mechanics
}

export type StaffRole = 'owner' | 'reviewer' | 'viewer'

/** GET /admin/staff (#226). */
export type StaffMember = {
  id: number
  full_name: string
  email: string | null
  role: StaffRole | null // null once access is removed
  status: 'active' | 'invited' | 'removed'
  last_sign_in_at: string | null
}

export type StaffCode = { code: string; expires_at: string }
export type NewStaffResult = { staff: StaffMember; invite: StaffCode }
export type NewStaffInput = { full_name: string; email: string; role: StaffRole }

/** GET /admin/users (#226): masked contact details, counts only. */
export type UserRow = {
  id: number
  full_name: string
  role: Role
  staff_role: StaffRole | null
  email: string | null // masked: a***@gmail.com
  phone: string | null // masked: +233 24 *** 4567
  joined_at: string
  last_sign_in_at: string | null
  vehicles: number
  services_logged: number
}

/** null means "fewer than 5" for counts about drivers (#226). */
export type Count = { label: string; count: number | null }

/** GET /admin/usage (#226). */
export type Usage = {
  generated_at: string
  min_count: number
  drivers: number | null
  new_drivers_7d: number | null
  vehicles: number | null
  vehicles_by_model: Count[]
  services_logged: number | null
  services_logged_7d: number | null
  weekly: { week_start: string; sign_ups: number | null; services_logged: number | null }[]
  period_start: string
  period_sign_ups: number | null
  period_services_logged: number | null
  listings: number
  listings_by_status: Count[]
  published: number
  available_now: number
  job_requests_by_status: Count[]
  complaints_by_status: Count[]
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

export type Verification = 'assessed' | 'self_reported' | 'pending'

export type MechanicService = {
  category: string
  label: string
  verification: Verification
  assessed_on: string | null // "YYYY-MM-DD"
  assessor?: string | null // who assessed this service; null unless assessed (#184)
  basis?: string | null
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
  actor_deleted?: boolean | null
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
  owner_name?: string | null // listings added by an admin (#162, #209); admin-only
  owner_phone?: string | null
  references?: string | null
  history: MechanicChange[]
}

/** PUT /admin/mechanics/{id}/assessment. Omitted fields keep their stored value (#157). */
export type ServiceAssessmentInput = {
  category: string
  verification: Verification
  assessor: string | null
  assessed_on: string | null
  basis: string | null // ignored by the API until per-service basis lands (#157)
}

export type AssessmentInput = {
  assessment_status: AssessmentStatus
  assessor?: string | null
  assessed_on?: string | null
  assessment_basis?: string | null
  suspension_reason?: string | null
  services?: ServiceAssessmentInput[]
}

/** The contract's paginated list shape. `Page<AdminMechanic>` works like Dart generics. */
export type Page<T> = {
  items: T[]
  page: number
  page_size: number
  total: number
}

// ---- Complaints (US-14, contract: admin complaints) ----

export type ComplaintStatus = 'open' | 'dismissed' | 'upheld'

export type Complaint = {
  id: number
  mechanic_id: string
  description: string
  mechanic_response: string | null
  status: ComplaintStatus
  created_at: string
  resolved_at: string | null
}

// ---- Add a mechanic (#162). Proposed request: POST /admin/mechanics does not exist yet. ----

export type NewMechanicInput = {
  name: string
  owner_name: string
  owner_phone: string // E.164, e.g. +233241234567 (D-003)
  neighbourhood: string
  service_radius_km: number
  services: string[] // service category ids, all start self-reported
  references: string | null
}

/** H6s: the one-time sign-in code from POST /admin/mechanics (#209). Shown once; only a hash is kept. */
export type MechanicInvite = {
  code: string // "K7QM-2XWD-9HNP"
  expires_at: string // ISO datetime, 7 days after creation
  sms_sent: boolean // false when the SMS toolkit is off or the text failed
}

export type NewMechanicResult = { mechanic: AdminMechanic; invite: MechanicInvite }

export type ServiceCategory = { id: string; label: string; searchable: boolean }
export type Neighbourhood = { name: string }

/** GET /admin/assistant/usage: anonymous counts, no message content (NFR-06). */
export type AssistantUsage = {
  days: number
  since: string // YYYY-MM-DD, first day counted
  totals: {
    messages: number
    errors: number
    limited: number
    searched_mechanics: number
    needs_location: number
    avg_latency_ms: number | null
  }
  by_day: { date: string; messages: number; errors: number; limited: number }[]
  by_input: Record<string, number> // text, photo, sound
  by_topic: Record<string, number> // brakes, engine, electrical, tyres, cooling, other
  by_urgency: Record<string, number> // none, soon, stop
}
