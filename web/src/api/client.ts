// One place that talks HTTP, like ApiClient in the Flutter app.
// Screens never call fetch() directly; they call functions in api/*.ts.

/** Every API error uses one shape: {"error": {"code", "message"}} (contract.md). */
export class ApiError extends Error {
  readonly status: number
  readonly code: string

  constructor(status: number, code: string, message: string) {
    super(message)
    this.name = 'ApiError'
    this.status = status
    this.code = code
  }
}

type Options = {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE'
  body?: unknown
  token?: string | null
}

let onUnauthorized: (() => void) | null = null

/** Called on any 401 (expired or bad token), so the app can sign the admin out. */
export function setUnauthorizedHandler(handler: (() => void) | null) {
  onUnauthorized = handler
}

/**
 * Calls the AutoCare API and returns the parsed JSON as type T.
 * `<T>` is a generic, the same idea as Dart's `Future<T>`.
 */
export async function apiFetch<T>(path: string, { method = 'GET', body, token }: Options = {}): Promise<T> {
  const headers: Record<string, string> = { Accept: 'application/json' }
  if (body !== undefined) headers['Content-Type'] = 'application/json'
  if (token) headers.Authorization = `Bearer ${token}`

  let res: Response
  try {
    res = await fetch(`/api/v1${path}`, {
      method,
      headers,
      body: body === undefined ? undefined : JSON.stringify(body),
    })
  } catch {
    throw new ApiError(0, 'network_error', 'Cannot reach the AutoCare server. Check your connection and try again.')
  }

  if (!res.ok) {
    const data = await res.json().catch(() => null)
    const error = data?.error
    if (res.status === 401 && token) onUnauthorized?.()
    throw new ApiError(res.status, error?.code ?? 'unknown_error', error?.message ?? `Request failed (${res.status})`)
  }

  if (res.status === 204) return undefined as T
  return (await res.json()) as T
}
