import { useEffect, useState } from 'react'
import { ApiError } from '../../api/client'
import { useAuth } from '../auth/authContext'

/** A 404/405 here means the server is older than this page, not that something is missing. */
function explain(err: unknown, failMessage: string): string {
  if (err instanceof ApiError && (err.status === 404 || err.status === 405)) {
    return `${failMessage} This server doesn't have this feature yet.`
  }
  return err instanceof ApiError ? err.message : failMessage
}

export type Loadable<T> = { kind: 'loading' } | { kind: 'error'; message: string } | { kind: 'ready'; data: T }

/**
 * Loads data with the signed-in token, and loads again when `key` changes or reload() is
 * called. Answers that arrive after the page moved on are ignored.
 */
export function useApi<T>(load: (token: string) => Promise<T>, key: string, failMessage: string) {
  const { session } = useAuth()
  const token = session?.token
  const [attempt, setAttempt] = useState(0)
  const requestKey = `${key}|${attempt}`
  const [result, setResult] = useState<{ key: string; state: Loadable<T> } | null>(null)

  useEffect(() => {
    if (!token) return
    let cancelled = false
    load(token).then(
      (data) => !cancelled && setResult({ key: requestKey, state: { kind: 'ready', data } }),
      (err: unknown) =>
        !cancelled &&
        setResult({
          key: requestKey,
          state: { kind: 'error', message: explain(err, failMessage) },
        }),
    )
    return () => {
      cancelled = true
    }
    // `load` is a new function each render; `key` says when to load again.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token, requestKey])

  const state: Loadable<T> = result?.key === requestKey ? result.state : { kind: 'loading' }
  return { state, reload: () => setAttempt((n) => n + 1) }
}
