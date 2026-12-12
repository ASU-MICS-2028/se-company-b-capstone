import { useEffect, useState } from 'react'
import { listMechanics } from '../../api/admin'
import type { AssessmentStatus } from '../../domain/types'
import { useAuth } from '../auth/authContext'

export type StatusCounts = Record<AssessmentStatus | 'all', number>

const STATUSES: AssessmentStatus[] = ['assessed', 'pending', 'self_reported', 'suspended']

/**
 * The numbers on the filter chips (Figma H1). The API has no count endpoint, so this asks
 * for one item per status and reads `total`: five tiny requests, all at once.
 * Returns null until they arrive, or if any fails (the chips then show no numbers).
 */
export function useStatusCounts(refreshKey: number): StatusCounts | null {
  const { session } = useAuth()
  const token = session?.token
  const [counts, setCounts] = useState<StatusCounts | null>(null)

  useEffect(() => {
    if (!token) return
    let cancelled = false
    const filters: (AssessmentStatus | undefined)[] = [undefined, ...STATUSES]
    Promise.all(filters.map((status) => listMechanics(token, { page: 1, pageSize: 1, status }))).then(
      ([all, ...rest]) => {
        if (cancelled) return
        const next = { all: all.total } as StatusCounts
        STATUSES.forEach((s, i) => (next[s] = rest[i].total))
        setCounts(next)
      },
      () => !cancelled && setCounts(null),
    )
    return () => {
      cancelled = true
    }
  }, [token, refreshKey])

  return counts
}
