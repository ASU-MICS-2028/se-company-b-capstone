import type {
  AdminMechanic,
  AssistantUsage,
  AssessmentInput,
  AssessmentStatus,
  Complaint,
  Neighbourhood,
  NewMechanicInput,
  NewMechanicResult,
  NewStaffInput,
  NewStaffResult,
  StaffCode,
  StaffMember,
  StaffRole,
  Usage,
  UserRow,
  Page,
  ServiceCategory,
} from '../domain/types'
import { apiFetch } from './client'

/** GET /admin/mechanics/{id}: one listing with its change history (newest first). */
export function getMechanic(token: string, id: string): Promise<AdminMechanic> {
  return apiFetch<AdminMechanic>(`/admin/mechanics/${encodeURIComponent(id)}`, { token })
}

/** PUT /admin/mechanics/{id}/assessment: returns the updated listing. */
export function updateAssessment(token: string, id: string, body: AssessmentInput): Promise<AdminMechanic> {
  return apiFetch<AdminMechanic>(`/admin/mechanics/${encodeURIComponent(id)}/assessment`, {
    method: 'PUT',
    body,
    token,
  })
}

/** PUT /mechanics/{id}/availability: an admin can set it for the mechanic (US-13). */
export function updateAvailability(
  token: string,
  id: string,
  status: 'available' | 'busy' | 'unavailable',
): Promise<unknown> {
  return apiFetch(`/mechanics/${encodeURIComponent(id)}/availability`, { method: 'PUT', body: { status }, token })
}

export type ListMechanicsQuery = {
  page: number
  pageSize: number
  status?: AssessmentStatus // undefined = all
  q?: string // garage name, ID or area
}

/** GET /admin/mechanics: every listing, including suspended, unpublished and demo. */
export function listMechanics(token: string, { page, pageSize, status, q }: ListMechanicsQuery): Promise<Page<AdminMechanic>> {
  const params = new URLSearchParams({ page: String(page), page_size: String(pageSize) })
  if (status) params.set('status', status)
  if (q?.trim()) params.set('q', q.trim())
  return apiFetch<Page<AdminMechanic>>(`/admin/mechanics?${params}`, { token })
}

// ---- Complaints (US-14). Sample data until #126 implements them. ----

export function listComplaints(token: string, mechanicId: string): Promise<Complaint[]> {
  return apiFetch<Complaint[]>(`/admin/mechanics/${encodeURIComponent(mechanicId)}/complaints`, { token })
}

export function recordComplaint(token: string, mechanicId: string, description: string): Promise<Complaint> {
  return apiFetch<Complaint>(`/admin/mechanics/${encodeURIComponent(mechanicId)}/complaints`, {
    method: 'POST',
    body: { description },
    token,
  })
}

export function updateComplaint(
  token: string,
  complaintId: number,
  body: { mechanic_response?: string; status?: 'dismissed' | 'upheld' },
): Promise<Complaint> {
  return apiFetch<Complaint>(`/admin/complaints/${complaintId}`, { method: 'PATCH', body, token })
}

// ---- Add a mechanic (#162, backend in #209) ----

/** POST /admin/mechanics: the new listing and the owner's one-time sign-in code (H6s). */
export function createMechanic(token: string, body: NewMechanicInput): Promise<NewMechanicResult> {
  return apiFetch<NewMechanicResult>('/admin/mechanics', { method: 'POST', body, token })
}

export function listServiceCategories(): Promise<ServiceCategory[]> {
  return apiFetch<ServiceCategory[]>('/service-categories')
}

export function listNeighbourhoods(): Promise<Neighbourhood[]> {
  return apiFetch<Neighbourhood[]>('/neighbourhoods')
}

// ---- Staff, Users and Usage (#226) ----

export function listStaff(token: string): Promise<StaffMember[]> {
  return apiFetch<StaffMember[]>('/admin/staff', { token })
}

export function issueStaff(token: string, body: NewStaffInput): Promise<NewStaffResult> {
  return apiFetch<NewStaffResult>('/admin/staff', { method: 'POST', body, token })
}

export function changeStaffRole(token: string, id: number, role: StaffRole): Promise<StaffMember> {
  return apiFetch<StaffMember>(`/admin/staff/${id}`, { method: 'PATCH', body: { role }, token })
}

export function removeStaff(token: string, id: number): Promise<void> {
  return apiFetch<void>(`/admin/staff/${id}`, { method: 'DELETE', token })
}

export function newStaffCode(token: string, id: number): Promise<StaffCode> {
  return apiFetch<StaffCode>(`/admin/staff/${id}/invite`, { method: 'POST', token })
}

export function listUsers(
  token: string,
  { page, pageSize, role, q }: { page: number; pageSize: number; role?: string; q?: string },
): Promise<Page<UserRow>> {
  const params = new URLSearchParams({ page: String(page), page_size: String(pageSize) })
  if (role) params.set('role', role)
  if (q?.trim()) params.set('q', q.trim())
  return apiFetch<Page<UserRow>>(`/admin/users?${params}`, { token })
}

/** GET /admin/usage: `weeks` (1-52) or `since` (YYYY-MM-DD) sets the trend period. */
export function getUsage(token: string, period: { weeks?: number; since?: string } = {}): Promise<Usage> {
  const params = new URLSearchParams()
  if (period.since) params.set('since', period.since)
  else if (period.weeks) params.set('weeks', String(period.weeks))
  const query = params.toString()
  return apiFetch<Usage>(`/admin/usage${query ? `?${query}` : ''}`, { token })
}

// ---- Assistant usage ----

/** GET /admin/assistant/usage: what kind of messages the assistant gets, last `days` days. */
export function getAssistantUsage(token: string, days: number): Promise<AssistantUsage> {
  return apiFetch<AssistantUsage>(`/admin/assistant/usage?days=${days}`, { token })
}
