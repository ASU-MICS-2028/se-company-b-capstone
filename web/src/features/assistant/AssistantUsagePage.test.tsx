import { fireEvent, render, screen, within } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, beforeEach, expect, it, vi } from 'vitest'
import { AppRoutes } from '../../app/AppRoutes'
import type { AssistantUsage } from '../../domain/types'
import { json } from '../../test/fixtures'
import { AuthProvider } from '../auth/AuthProvider'
import { clearSession, saveSession } from '../auth/session'

const usage = (days: number): AssistantUsage => ({
  days,
  since: '2026-12-11',
  totals: { messages: 42, errors: 1, limited: 3, searched_mechanics: 9, needs_location: 4, avg_latency_ms: 3810 },
  by_day: [
    { date: '2026-12-16', messages: 5, errors: 0, limited: 0 },
    { date: '2026-12-17', messages: 7, errors: 1, limited: 3 },
  ],
  by_input: { text: 40, photo: 6, sound: 3 },
  by_topic: { brakes: 11, engine: 14, electrical: 6, tyres: 3, cooling: 5, other: 3 },
  by_urgency: { none: 25, soon: 14, stop: 3 },
})

function stubApi() {
  const urls: string[] = []
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string) => {
      urls.push(url)
      if (url === '/api/health') return json(200, { status: 'ok', version: 'test', db: 'ok' })
      return json(200, usage(Number(new URL(url, 'http://x').searchParams.get('days'))))
    }),
  )
  return urls
}

beforeEach(() =>
  saveSession({
    token: 'admin-token',
    user: { id: 1, full_name: 'Efua Admin', email: 'efua@example.com', phone: null, role: 'admin' },
    expiresAt: Date.now() + 60_000,
  }),
)
afterEach(() => {
  clearSession()
  vi.unstubAllGlobals()
})

it('shows the counts and switches to 30 days', async () => {
  const urls = stubApi()
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/assistant']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
  // Answered share: 42 of 46 asked (1 failed, 3 over the limit).
  const gauge = await screen.findByRole('region', { name: 'Questions answered' })
  expect(gauge).toHaveTextContent('42 of 46')
  expect(gauge).toHaveTextContent('1 failed · 3 over the daily limit')
  expect(screen.getByText('Searched for mechanics').nextSibling).toHaveTextContent('9')
  expect(screen.getByText('Average time to answer').nextSibling).toHaveTextContent('3.8 s')
  expect(screen.getByRole('note')).toHaveTextContent('told 3 drivers to stop driving now')

  // Every chart keeps its numbers in a table too.
  const topics = screen.getByRole('figure', { name: 'Topic' })
  fireEvent.click(within(topics).getByText('Show as a table'))
  expect(within(topics).getByRole('row', { name: 'Brakes 11' })).toBeInTheDocument()
  const inputs = screen.getByRole('figure', { name: 'What drivers sent' })
  fireEvent.click(within(inputs).getByText('Show as a table'))
  expect(within(inputs).getByRole('row', { name: 'Photo 6' })).toBeInTheDocument()

  expect(screen.getByRole('link', { name: 'Assistant usage' })).toHaveAttribute('aria-current', 'page')
  expect(urls).toContain('/api/v1/admin/assistant/usage?days=7')

  fireEvent.click(screen.getByRole('button', { name: 'Last 30 days' }))
  await screen.findByRole('region', { name: 'Questions answered' })
  expect(urls).toContain('/api/v1/admin/assistant/usage?days=30')
  expect(screen.getByRole('button', { name: 'Last 30 days' })).toHaveAttribute('aria-pressed', 'true')
})

it('says so when nobody has asked the assistant yet', async () => {
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string) =>
      url === '/api/health'
        ? json(200, { status: 'ok', version: 'test', db: 'ok' })
        : json(200, {
            ...usage(7),
            totals: { messages: 0, errors: 0, limited: 0, searched_mechanics: 0, needs_location: 0, avg_latency_ms: null },
          }),
    ),
  )
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={['/assistant']}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
  expect(await screen.findByText('No questions for the assistant yet')).toBeInTheDocument()
})
