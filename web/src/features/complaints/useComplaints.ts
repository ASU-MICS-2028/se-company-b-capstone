import { useEffect, useState } from 'react'
import { listComplaints } from '../../api/admin'
import { ApiError } from '../../api/client'
import type { Complaint } from '../../domain/types'
import { useAuth } from '../auth/authContext'

export type ComplaintsState =
  | { kind: 'loading' }
  | { kind: 'error'; message: string }
  | { kind: 'ready'; items: Complaint[] }

/** Complaints for one listing. `reload` fetches again after a change. */
export function useComplaints(mechanicId: string) {
  const { session } = useAuth()
  const token = session?.token
  const [attempt, setAttempt] = useState(0)
  const requestKey = `${mechanicId}|${attempt}`
  const [result, setResult] = useState<{ key: string; state: ComplaintsState } | null>(null)

  useEffect(() => {
    if (!token) return
    let cancelled = false
    listComplaints(token, mechanicId).then(
      (items) => !cancelled && setResult({ key: requestKey, state: { kind: 'ready', items } }),
      (err: unknown) =>
        !cancelled &&
        setResult({
          key: requestKey,
          state: { kind: 'error', message: err instanceof ApiError ? err.message : 'Could not load complaints.' },
        }),
    )
    return () => {
      cancelled = true
    }
  }, [token, mechanicId, requestKey])

  // Keep showing the old list while reloading, so the page doesn't jump.
  const state: ComplaintsState =
    result?.key === requestKey ? result.state : result?.state.kind === 'ready' ? result.state : { kind: 'loading' }
  return { state, reload: () => setAttempt((n) => n + 1) }
}
