import { ApiError } from '../api/client'
import type { Messages } from './en'

/**
 * The text to show for a failed request. English keeps the server's message (as before);
 * French maps the error code, since the server only speaks English. Unknown codes and
 * non-API errors show `fallback`.
 */
export function errorText(t: Messages, err: unknown, fallback: string = t.genericError): string {
  if (!(err instanceof ApiError)) return fallback
  if (err.code === 'invalid_credentials') return t.wrongDetails
  if (t.serverMessages) return err.message || fallback
  return t.errorCodes[err.code] ?? fallback
}
