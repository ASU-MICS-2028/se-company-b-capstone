import { fireEvent, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { AppRoutes } from '../../app/AppRoutes'
import type { Role } from '../../domain/types'
import { AuthProvider } from './AuthProvider'
import { clearSession } from './session'
import { usage } from '../../test/fixtures'

const json = (status: number, body: unknown) =>
  Promise.resolve({ ok: status < 300, status, json: () => Promise.resolve(body) } as Response)

/** Fake API: the log-in answer is given per test; health and listings always answer. */
function stubApi(login: () => Promise<Response>) {
  const fetchMock = vi.fn((url: string) => {
    if (url === '/api/v1/auth/login') return login()
    if (url === '/api/health') return json(200, { status: 'ok', version: 'test', db: 'ok' })
    if (url.startsWith('/api/v1/admin/usage')) return json(200, usage())
    return json(200, { items: [], page: 1, page_size: 20, total: 0 })
  })
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

const loginAs = (role: Role) => () =>
  json(200, {
    access_token: 'token-123',
    token_type: 'bearer',
    expires_in: 43200,
    user: { id: 1, full_name: 'Kofi Admin', email: 'kofi@example.com', phone: null, role },
  })

function renderApp(path = '/') {
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={[path]}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
}

function submit(loginId = 'kofi@example.com', password = 'Demo-pass-2026') {
  fireEvent.change(screen.getByLabelText('Work email'), { target: { value: loginId } })
  fireEvent.change(screen.getByLabelText('Password'), { target: { value: password } })
  fireEvent.click(screen.getByRole('button', { name: 'Log in' }))
}

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

describe('admin log-in', () => {
  it('sends a signed-out visitor to the log-in page', () => {
    stubApi(loginAs('admin'))
    renderApp('/')
    expect(screen.getByRole('heading', { name: 'Staff log in' })).toBeInTheDocument()
  })

  it('lets an admin in and shows the listings page', async () => {
    const fetchMock = stubApi(loginAs('admin'))
    renderApp('/login')

    submit()

    expect(await screen.findByRole('heading', { name: /, Kofi$/ })).toBeInTheDocument()
    expect(screen.getByText('Kofi Admin')).toBeInTheDocument()
    expect(fetchMock).toHaveBeenCalledWith('/api/v1/auth/login', expect.objectContaining({ method: 'POST' }))
  })

  it('refuses a driver with the no-access screen (H00) and stores nothing', async () => {
    stubApi(loginAs('driver'))
    renderApp('/login')

    submit('ama@example.com')

    expect(await screen.findByRole('heading', { name: 'This page is for Nkenten staff' })).toBeInTheDocument()
    expect(screen.getByText(/This account doesn't have staff access/)).toBeInTheDocument()
    expect(screen.queryByText(/Kofi Admin/)).not.toBeInTheDocument() // no personal details shown (NFR-06)
    expect(sessionStorage.length).toBe(0)

    fireEvent.click(screen.getByRole('button', { name: 'Log in as staff' }))
    expect(screen.getByRole('heading', { name: 'Staff log in' })).toBeInTheDocument()
    expect(screen.getByLabelText('Password')).toHaveValue('')
  })

  it('keeps Log in disabled until a full email and a password are entered', () => {
    stubApi(loginAs('admin'))
    renderApp('/login')
    const button = screen.getByRole('button', { name: 'Log in' })
    expect(button).toBeDisabled()
    fireEvent.change(screen.getByLabelText('Work email'), { target: { value: 'kofi@example' } })
    fireEvent.change(screen.getByLabelText('Password'), { target: { value: 'secret' } })
    expect(button).toBeDisabled() // email not complete yet
    fireEvent.change(screen.getByLabelText('Work email'), { target: { value: 'kofi@example.com' } })
    expect(button).toBeEnabled()
    fireEvent.change(screen.getByLabelText('Password'), { target: { value: '' } })
    expect(button).toBeDisabled()
  })

  it('explains a wrong password', async () => {
    stubApi(() => json(401, { error: { code: 'invalid_credentials', message: 'Invalid credentials' } }))
    renderApp('/login')

    submit('kofi@example.com', 'wrong')

    expect(await screen.findByRole('alert')).toHaveTextContent("That email and password don't match a staff account")
  })

  it('signs out and returns to the log-in page', async () => {
    stubApi(loginAs('admin'))
    renderApp('/login')
    submit()
    await screen.findByRole('heading', { name: /, Kofi$/ })

    fireEvent.click(screen.getByRole('button', { name: 'Sign out' }))

    expect(screen.getByRole('button', { name: 'Log in' })).toBeInTheDocument()
    expect(sessionStorage.length).toBe(0)
  })
})
