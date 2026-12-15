import { fireEvent, render, screen, within } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, beforeEach, expect, it, vi } from 'vitest'
import { AppRoutes } from '../../app/AppRoutes'
import type { AdminMechanic, Complaint } from '../../domain/types'
import { json, mechanic } from '../../test/fixtures'
import { AuthProvider } from '../auth/AuthProvider'
import { clearSession, saveSession } from '../auth/session'

type Call = { url: string; method: string; body: unknown }

const complaint = (overrides: Partial<Complaint> = {}): Complaint => ({
  id: 4,
  mechanic_id: 'M01',
  description: 'Was charged for new brake pads but the old ones were refitted.',
  mechanic_response: null,
  status: 'open',
  created_at: '2026-11-20T09:00:00Z',
  resolved_at: null,
  ...overrides,
})

function stubApi(listing: AdminMechanic, complaints: Complaint[]) {
  const calls: Call[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string, init: RequestInit = {}) => {
      const method = init.method ?? 'GET'
      const body = init.body ? JSON.parse(init.body as string) : undefined
      calls.push({ url, method, body })
      if (url === '/api/health') return json(200, { status: 'ok', version: 'test', db: 'ok' })
      if (url.endsWith('/complaints') && method === 'GET') return json(200, complaints)
      if (url.endsWith('/complaints') && method === 'POST') return json(201, complaint({ id: 6, description: body.description }))
      if (url.startsWith('/api/v1/admin/complaints/')) return json(200, complaint({ ...body }))
      if (url.endsWith('/assessment')) return json(200, mechanic({ assessment_status: 'suspended', suspension_reason: body.suspension_reason }))
      return json(200, listing)
    }),
  )
  return calls
}

const writes = (calls: Call[]) => calls.filter((c) => c.method !== 'GET')

function renderPage() {
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/mechanics/M01/complaints']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
}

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

it('shows each complaint with the driver quote and its status', async () => {
  stubApi(mechanic(), [complaint()])
  renderPage()
  expect(await screen.findByRole('heading', { name: /Complaints · Kojo Auto Works/ })).toBeInTheDocument()
  const card = screen.getByRole('article', { name: 'Complaint #C-004 · 20 Nov 2026' })
  expect(within(card).getByText(/From a driver: “Was charged for new brake pads/)).toBeInTheDocument()
  expect(within(card).getByText('Open')).toBeInTheDocument()
})

it('records a new complaint; the button waits for a description', async () => {
  const calls = stubApi(mechanic(), [])
  renderPage()
  const button = await screen.findByRole('button', { name: 'Record complaint' })
  expect(button).toBeDisabled()
  fireEvent.change(screen.getByLabelText('What happened'), { target: { value: '   ' } })
  expect(button).toBeDisabled()
  fireEvent.change(screen.getByLabelText('What happened'), { target: { value: 'No-show for a booked brake check' } })
  fireEvent.click(button)
  expect(await screen.findByText('Complaint #C-006 recorded. Status: Open.')).toBeInTheDocument()
  expect(writes(calls)).toEqual([
    { url: '/api/v1/admin/mechanics/M01/complaints', method: 'POST', body: { description: 'No-show for a booked brake check' } },
  ])
})

it('records the mechanic response', async () => {
  const calls = stubApi(mechanic(), [complaint()])
  renderPage()
  const card = await screen.findByRole('article')
  const save = within(card).getByRole('button', { name: 'Save response' })
  expect(save).toBeDisabled()
  fireEvent.change(within(card).getByLabelText(/Mechanic's response/), { target: { value: 'The pads were new.' } })
  fireEvent.click(save)
  expect(await screen.findByText('Response added to complaint #C-004.')).toBeInTheDocument()
  expect(writes(calls)[0]).toMatchObject({ url: '/api/v1/admin/complaints/4', method: 'PATCH', body: { mechanic_response: 'The pads were new.' } })
})

it('explains the steps, and waits for the mechanic\'s response before a decision', async () => {
  stubApi(mechanic(), [complaint()])
  renderPage()
  expect(await screen.findByText(/Drivers report problems to Nkenten by phone or WhatsApp/)).toBeInTheDocument()
  const card = screen.getByRole('article')
  expect(within(card).getByRole('button', { name: 'Uphold complaint' })).toBeDisabled()
  expect(within(card).getByRole('button', { name: 'Dismiss complaint' })).toBeDisabled()
  expect(within(card).getByText(/Speak to the mechanic first/)).toBeInTheDocument()
})

it.each([
  ['Uphold complaint', 'upheld'],
  ['Dismiss complaint', 'dismissed'],
])('%s asks to confirm first', async (button, status) => {
  const calls = stubApi(mechanic(), [complaint({ mechanic_response: 'The pads were new.' })])
  renderPage()
  fireEvent.click(await screen.findByRole('button', { name: button }))
  expect(writes(calls)).toHaveLength(0)
  const dialog = screen.getByRole('dialog', { name: `${button.split(' ')[0]} complaint #C-004?` })
  fireEvent.click(within(dialog).getByRole('button', { name: button }))
  expect(await screen.findByText(`Complaint #C-004 ${status}.`)).toBeInTheDocument()
  expect(writes(calls)[0]).toMatchObject({ method: 'PATCH', body: { status } })
})

it('shows the suspension notice with Lift suspension', async () => {
  stubApi(mechanic({ assessment_status: 'suspended', suspension_reason: 'Complaint #C-004 under review' }), [complaint()])
  renderPage()
  expect(await screen.findByText(/This listing is suspended: Complaint #C-004 under review/)).toBeInTheDocument()
  expect(screen.getByRole('button', { name: 'Lift suspension' })).toBeInTheDocument()
})

it('the sidebar Complaints page lists listings to choose from', async () => {
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string) =>
      url === '/api/health'
        ? json(200, { status: 'ok', version: 'test', db: 'ok' })
        : json(200, { items: [mechanic()], page: 1, page_size: 100, total: 1 }),
    ),
  )
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/complaints']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
  const link = await screen.findByRole('link', { name: 'Kojo Auto Works' })
  expect(link).toHaveAttribute('href', '/mechanics/M01/complaints')
  expect(screen.getByRole('link', { name: /Complaints/, current: 'page' })).toBeInTheDocument()
})
