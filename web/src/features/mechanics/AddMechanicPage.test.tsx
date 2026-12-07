import { fireEvent, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, beforeEach, expect, it, vi } from 'vitest'
import { AppRoutes } from '../../app/AppRoutes'
import { json, mechanic, page } from '../../test/fixtures'
import { AuthProvider } from '../auth/AuthProvider'
import { clearSession, saveSession } from '../auth/session'
import { NOT_CONNECTED } from './AddMechanicPage'

type Call = { url: string; method: string; body: unknown }

function stubApi(create: () => Promise<Response>) {
  const calls: Call[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string, init: RequestInit = {}) => {
      const method = init.method ?? 'GET'
      calls.push({ url, method, body: init.body ? JSON.parse(init.body as string) : undefined })
      if (url === '/api/health') return json(200, { status: 'ok', version: 'test', db: 'ok' })
      if (url === '/api/v1/service-categories') {
        return json(200, [
          { id: 'oil_service', label: 'Oil and filter service', searchable: true },
          { id: 'brake_service', label: 'Brake inspection and repair', searchable: true },
          { id: 'ev_high_voltage', label: 'EV high-voltage', searchable: false },
        ])
      }
      if (url === '/api/v1/neighbourhoods') return json(200, [{ name: 'Osu' }, { name: 'Labone' }])
      if (url === '/api/v1/admin/mechanics' && method === 'POST') return create()
      return json(200, page([mechanic()]))
    }),
  )
  return calls
}

function renderPage() {
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/mechanics/new']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
}

async function fill() {
  fireEvent.change(await screen.findByLabelText('Garage name'), { target: { value: 'Tema Motorway Garage' } })
  fireEvent.change(screen.getByLabelText("Owner's name"), { target: { value: 'Kwesi Boateng' } })
  fireEvent.change(screen.getByLabelText("Owner's phone"), { target: { value: '024 123 4567' } })
  fireEvent.change(screen.getByLabelText('Neighbourhood'), { target: { value: 'Osu' } })
  fireEvent.change(screen.getByLabelText('Works within (km)'), { target: { value: '15' } })
  fireEvent.click(screen.getByLabelText('Brake inspection and repair'))
}

const create = () => screen.getByRole('button', { name: 'Create listing' })

beforeEach(() =>
  saveSession({
    token: 'admin-token',
    user: { id: 1, full_name: 'Efua Admin', email: 'efua@example.com', phone: null, role: 'admin' },
    expiresAt: Date.now() + 60_000,
  }),
)
afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

it('only offers searchable services, and Create waits for a valid form', async () => {
  stubApi(() => json(201, mechanic()))
  renderPage()
  await screen.findByLabelText('Garage name')
  expect(screen.queryByLabelText('EV high-voltage')).not.toBeInTheDocument()
  expect(create()).toBeDisabled()

  await fill()
  expect(create()).toBeEnabled()

  fireEvent.change(screen.getByLabelText("Owner's phone"), { target: { value: '12345' } })
  expect(screen.getByText('Enter a Ghana mobile number, e.g. 024 123 4567.')).toBeInTheDocument()
  expect(create()).toBeDisabled()
})

it('sends the proposed request and returns to the listings with a message', async () => {
  const calls = stubApi(() => json(201, mechanic({ id: 'M11', name: 'Tema Motorway Garage', is_demo: false })))
  renderPage()
  await fill()
  fireEvent.click(create())
  expect(await screen.findByText(/Listing created for Tema Motorway Garage/)).toBeInTheDocument()
  expect(screen.getByRole('heading', { name: 'Mechanic listings' })).toBeInTheDocument()
  expect(calls.find((c) => c.method === 'POST')?.body).toEqual({
    name: 'Tema Motorway Garage',
    owner_name: 'Kwesi Boateng',
    owner_phone: '+233241234567',
    neighbourhood: 'Osu',
    service_radius_km: 15,
    services: ['brake_service'],
    references: null,
  })
})

it.each([404, 405])('says the API isn’t connected yet when it answers %i', async (status) => {
  stubApi(() => json(status, { error: { code: 'not_found', message: 'Not Found' } }))
  renderPage()
  await fill()
  fireEvent.click(create())
  expect(await screen.findByRole('alert')).toHaveTextContent(NOT_CONNECTED)
})

it('the listings page has an Add a mechanic button', async () => {
  stubApi(() => json(201, mechanic()))
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
  expect(await screen.findByRole('link', { name: 'Add a mechanic' })).toHaveAttribute('href', '/mechanics/new')
})
