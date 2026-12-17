import { fireEvent, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, expect, it, vi } from 'vitest'
import { AppRoutes } from '../../app/AppRoutes'
import { json, usage } from '../../test/fixtures'
import { stubApi } from '../../test/renderApp'
import { AuthProvider } from '../auth/AuthProvider'
import { clearSession } from '../auth/session'

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

it('checks the code, then sets a password and signs in (#226)', async () => {
  const calls = stubApi(({ url }) => {
    if (url === '/api/v1/auth/staff-invites/check') {
      return json(200, { full_name: 'Kofi Asante', email: 'kofi@nkenten.example', role: 'reviewer' })
    }
    if (url === '/api/v1/auth/staff-invites/accept') {
      return json(200, {
        access_token: 't',
        token_type: 'bearer',
        expires_in: 3600,
        user: { id: 9, full_name: 'Kofi Asante', email: 'kofi@nkenten.example', phone: null, role: 'admin', staff_role: 'reviewer' },
      })
    }
    if (url.startsWith('/api/v1/admin/usage')) return json(200, usage())
  })
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/set-password']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
  const go = screen.getByRole('button', { name: 'Continue' })
  expect(go).toBeDisabled()
  fireEvent.change(screen.getByLabelText('Sign-in code'), { target: { value: 'k7qm-2xwd-9hnp' } })
  fireEvent.click(go)
  expect(await screen.findByText(/Welcome, Kofi Asante/)).toHaveTextContent('Reviewer')

  const save = screen.getByRole('button', { name: 'Set password and sign in' })
  fireEvent.change(screen.getByLabelText('New password'), { target: { value: 'short' } })
  expect(save).toBeDisabled()
  fireEvent.change(screen.getByLabelText('New password'), { target: { value: 'Staff-pass-2026' } })
  fireEvent.change(screen.getByLabelText('Type it again'), { target: { value: 'Staff-pass-2025' } })
  expect(screen.getByText("The two passwords don't match.")).toBeInTheDocument()
  expect(save).toBeDisabled()
  fireEvent.change(screen.getByLabelText('Type it again'), { target: { value: 'Staff-pass-2026' } })
  fireEvent.click(save)

  expect(await screen.findByRole('heading', { name: /Kofi$/ })).toBeInTheDocument() // the Overview
  expect(calls.find((c) => c.url.endsWith('/accept'))?.body).toEqual({ code: 'k7qm-2xwd-9hnp', password: 'Staff-pass-2026' })
})

it('explains an expired code', async () => {
  stubApi(({ url }) =>
    url.endsWith('/check')
      ? json(410, { error: { code: 'invite_expired', message: 'This code has expired. Ask an Owner for a new one.' } })
      : undefined,
  )
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/set-password']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
  fireEvent.change(screen.getByLabelText('Sign-in code'), { target: { value: 'AAAA-BBBB-CCCC' } })
  fireEvent.click(screen.getByRole('button', { name: 'Continue' }))
  expect(await screen.findByRole('alert')).toHaveTextContent('This code has expired.')
})
