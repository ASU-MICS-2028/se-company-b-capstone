import { useEffect, useState } from 'react'
import { getMechanic } from '../../api/admin'
import { ApiError } from '../../api/client'
import type { AdminMechanic } from '../../domain/types'
import { useAuth } from '../auth/authContext'

export type MechanicState =
  | { kind: 'loading' }
  | { kind: 'error'; message: string; notFound: boolean }
  | { kind: 'ready'; mechanic: AdminMechanic }

/** Loads one listing. `replace` swaps in the listing a save returned, without a reload. */
export function useMechanic(id: string) {
  const { session } = useAuth()
  const token = session?.token
  const [attempt, setAttempt] = useState(0)
  const requestKey = `${id}|${attempt}`
  const [result, setResult] = useState<{ key: string; state: MechanicState } | null>(null)

  useEffect(() => {
    if (!token) return
    let cancelled = false
    getMechanic(token, id).then(
      (mechanic) => !cancelled && setResult({ key: requestKey, state: { kind: 'ready', mechanic } }),
      (err: unknown) =>
        !cancelled &&
        setResult({
          key: requestKey,
          state: {
            kind: 'error',
            message: err instanceof ApiError ? err.message : 'Could not load this listing.',
            notFound: err instanceof ApiError && err.status === 404,
          },
        }),
    )
    return () => {
      cancelled = true
    }
  }, [token, id, requestKey])

  const state: MechanicState = result?.key === requestKey ? result.state : { kind: 'loading' }
  return {
    state,
    reload: () => setAttempt((n) => n + 1),
    replace: (mechanic: AdminMechanic) => setResult({ key: requestKey, state: { kind: 'ready', mechanic } }),
  }
}
