import { fireEvent, render, screen, within } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { AppRoutes } from '../../app/AppRoutes'
import { json, mechanic, page } from '../../test/fixtures'
import { AuthProvider } from '../auth/AuthProvider'
import { clearSession, saveSession } from '../auth/session'

/** Fake API: answers /admin/mechanics with `listings(url)`; health is always ok. */
function stubApi(listings: (url: string) => Promise<Response>) {
  const fetchMock = vi.fn((url: string) =>
    url === '/api/health' ? json(200, { status: 'ok', version: 'test', db: 'ok' }) : listings(url),
  )
  vi.stubGlobal('fetch', fetchMock)
  return fetchMock
}

// The page's own requests; the chip counts ask for page_size=1 and are left out.
const listingCalls = (fetchMock: ReturnType<typeof stubApi>) =>
  fetchMock.mock.calls
    .map(([url]) => url)
    .filter((url) => url.startsWith('/api/v1/admin/mechanics') && !url.includes('page_size=1&') && !url.endsWith('page_size=1'))

function renderSignedIn() {
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/listings']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
}

beforeEach(() => {
  saveSession({
    token: 'admin-token',
    user: { id: 1, full_name: 'Kofi Admin', email: 'kofi@example.com', phone: null, role: 'admin' },
    expiresAt: Date.now() + 60_000,
  })
})

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

describe('mechanic listings', () => {
  it('lists every listing with its assessment, availability and demo label', async () => {
    stubApi(() =>
      json(
        200,
        page([
          mechanic(),
          mechanic({
            id: 'M08',
            name: 'Adabraka Brake Clinic',
            is_demo: false,
            assessment_status: 'suspended',
            suspension_reason: 'Complaint upheld',
            assessed_on: null,
            assessor: null,
          }),
        ]),
      ),
    )
    renderSignedIn()

    expect(screen.getByText('Loading listings…')).toBeInTheDocument()
    const rows = await screen.findAllByRole('row')
    expect(rows).toHaveLength(3) // header + 2 listings
    expect(screen.getByText('2 listings')).toBeInTheDocument()

    const demo = within(rows[1])
    expect(demo.getByText('DEMO')).toBeInTheDocument()
    expect(demo.getByText('Assessed by Nkenten')).toBeInTheDocument()
    expect(demo.getByText('Available')).toBeInTheDocument()
    expect(demo.getByText('Live in search')).toBeInTheDocument()

    // The details live in a quick view, so the row stays short.
    fireEvent.click(demo.getByRole('button', { name: 'Kojo Auto Works' }))
    const view = screen.getByRole('dialog', { name: /Kojo Auto Works/ })
    expect(within(view).getByText('15 Nov 2026')).toBeInTheDocument()
    expect(within(view).getByText(/^Available · reported/)).toBeInTheDocument()
    expect(within(view).getByRole('link', { name: 'Open listing' })).toHaveAttribute('href', '/mechanics/M01')
    expect(within(view).getByRole('button', { name: 'Close' })).toHaveFocus()
    fireEvent.keyDown(window, { key: 'Escape' })
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()

    const suspended = within(rows[2])
    expect(suspended.queryByText('DEMO')).not.toBeInTheDocument()
    expect(suspended.getAllByText('Suspended')).toHaveLength(2) // assessment + listing
  })

  it('sends the admin token', async () => {
    const fetchMock = stubApi(() => json(200, page([mechanic()])))
    renderSignedIn()
    await screen.findByText('Kojo Auto Works')

    expect(fetchMock).toHaveBeenCalledWith(
      '/api/v1/admin/mechanics?page=1&page_size=10',
      expect.objectContaining({ headers: expect.objectContaining({ Authorization: 'Bearer admin-token' }) }),
    )
  })

  it('filters by assessment status and goes back to page 1', async () => {
    const fetchMock = stubApi(() => json(200, page([mechanic()], 45)))
    renderSignedIn()
    await screen.findByText('Page 1 of 5')
    fireEvent.click(screen.getByRole('button', { name: 'Next' }))
    await screen.findByText('Page 2 of 5')

    fireEvent.click(screen.getByRole('button', { name: /^Pending/ }))
    expect(screen.getByRole('button', { name: /^Pending/ })).toHaveAttribute('aria-pressed', 'true')
    await screen.findByText('Page 1 of 5')

    expect(listingCalls(fetchMock)).toEqual([
      '/api/v1/admin/mechanics?page=1&page_size=10',
      '/api/v1/admin/mechanics?page=2&page_size=10',
      '/api/v1/admin/mechanics?page=1&page_size=10&status=pending',
    ])
  })

  it('says so when no listing matches', async () => {
    stubApi(() => json(200, page([])))
    renderSignedIn()
    expect(await screen.findByText('No listings match this filter.')).toBeInTheDocument()
  })

  it('shows an error and loads again on Try again', async () => {
    let calls = 0
    stubApi(() =>
      ++calls === 1
        ? json(500, { error: { code: 'internal', message: 'Server error' } })
        : json(200, page([mechanic()])),
    )
    renderSignedIn()

    expect(await screen.findByRole('alert')).toHaveTextContent('Server error')
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }))

    expect(await screen.findByText('Kojo Auto Works')).toBeInTheDocument()
  })

  it('signs the admin out when the token has expired', async () => {
    stubApi(() => json(401, { error: { code: 'unauthorized', message: 'Token expired' } }))
    renderSignedIn()
    expect(await screen.findByRole('button', { name: 'Log in' })).toBeInTheDocument()
  })

  it('shows a count on each filter chip (Figma H1)', async () => {
    stubApi((url) => {
      const status = new URL(url, 'http://x').searchParams.get('status')
      const totals: Record<string, number> = { assessed: 7, pending: 1, self_reported: 1, suspended: 1 }
      return json(200, page([mechanic()], status ? totals[status] : 10))
    })
    renderSignedIn()
    expect(await screen.findByRole('button', { name: 'All (10)' })).toHaveAttribute('aria-pressed', 'true')
    expect(screen.getByRole('button', { name: 'Assessed (7)' })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'Self-reported (1)' })).toBeInTheDocument()
  })
})
