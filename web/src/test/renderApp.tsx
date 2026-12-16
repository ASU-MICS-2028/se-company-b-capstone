import { render } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { vi } from 'vitest'
import { AppRoutes } from '../app/AppRoutes'
import type { StaffRole } from '../domain/types'
import { AuthProvider } from '../features/auth/AuthProvider'
import { saveSession } from '../features/auth/session'
import { json } from './fixtures'

export type Call = { url: string; method: string; body: unknown }
type Handler = (call: Call) => Promise<Response> | undefined

/** Fake API: `handler` answers what a test cares about; health and empty pages answer the rest. */
export function stubApi(handler: Handler) {
  const calls: Call[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string, init: RequestInit = {}) => {
      const call = { url, method: init.method ?? 'GET', body: init.body ? JSON.parse(init.body as string) : undefined }
      calls.push(call)
      if (url === '/api/health') return json(200, { status: 'ok', version: 'test', db: 'ok' })
      return handler(call) ?? json(200, { items: [], page: 1, page_size: 20, total: 0 })
    }),
  )
  return calls
}

/** Signs in as staff with the given console role and renders the app at `path`. */
export function renderAs(role: StaffRole | null, path: string) {
  saveSession({
    token: 'staff-token',
    user: { id: 1, full_name: 'Efua Mensah', email: 'efua@nkenten.example', phone: null, role: 'admin', staff_role: role },
    expiresAt: Date.now() + 60_000,
  })
  return render(
    <AuthProvider>
      <MemoryRouter initialEntries={[path]}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
}
