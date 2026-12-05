import type { AdminMechanic, AssessmentStatus, Page } from '../domain/types'
import { apiFetch } from './client'

export type ListMechanicsQuery = {
  page: number
  pageSize: number
  status?: AssessmentStatus // undefined = all
}

/** GET /admin/mechanics: every listing, including suspended, unpublished and demo. */
export function listMechanics(token: string, { page, pageSize, status }: ListMechanicsQuery): Promise<Page<AdminMechanic>> {
  const params = new URLSearchParams({ page: String(page), page_size: String(pageSize) })
  if (status) params.set('status', status)
  return apiFetch<Page<AdminMechanic>>(`/admin/mechanics?${params}`, { token })
}
