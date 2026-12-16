import { useEffect, useState } from 'react'
import { listMechanics } from '../../api/admin'
import { ApiError } from '../../api/client'
import type { AdminMechanic, AssessmentStatus, Page } from '../../domain/types'
import { useAuth } from '../auth/authContext'

export type MechanicsState =
  | { kind: 'loading' }
  | { kind: 'error'; message: string }
  | { kind: 'ready'; page: Page<AdminMechanic> }

/**
 * Loads one page of listings and reloads when page, status or retry changes.
 * A custom hook is a function that uses other hooks: it plays the part of a
 * Cubit here, holding the state that the page renders.
 */
export function useMechanics(page: number, pageSize: number, status: AssessmentStatus | undefined) {
  const { session } = useAuth()
  const token = session?.token
  const [attempt, setAttempt] = useState(0)
  // Remember which request a result belongs to, so a new request shows "loading".
  const requestKey = `${page}|${pageSize}|${status ?? ''}|${attempt}`
  const [result, setResult] = useState<{ key: string; state: MechanicsState } | null>(null)

  useEffect(() => {
    if (!token) return
    let cancelled = false // ignore answers that arrive after the user moved on
    listMechanics(token, { page, pageSize, status }).then(
      (data) => !cancelled && setResult({ key: requestKey, state: { kind: 'ready', page: data } }),
      (err: unknown) =>
        !cancelled &&
        setResult({
          key: requestKey,
          state: { kind: 'error', message: err instanceof ApiError ? err.message : 'Could not load listings.' },
        }),
    )
    return () => {
      cancelled = true
    }
  }, [token, page, pageSize, status, requestKey])

  const state: MechanicsState = result?.key === requestKey ? result.state : { kind: 'loading' }
  return { state, retry: () => setAttempt((n) => n + 1) }
}
