import { screen } from '@testing-library/react'
import { afterEach, expect, it, vi } from 'vitest'
import { json, mechanic, page, usage } from '../../test/fixtures'
import { renderAs, stubApi } from '../../test/renderApp'
import { clearSession } from '../auth/session'

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

it('shows the gauges and what needs attention (#226)', async () => {
  const calls = stubApi(({ url }) => {
    if (url.startsWith('/api/v1/admin/usage')) return json(200, usage())
    if (url.startsWith('/api/v1/admin/mechanics?')) {
      return json(200, page([mechanic({ id: 'M05', name: 'DEMO - Labone Fitters', assessment_status: 'pending' })]))
    }
  })
  renderAs('owner', '/')
  expect(screen.getByText('Loading the overview…')).toBeInTheDocument()
  expect(await screen.findByRole('heading', { name: /Efua$/ })).toBeInTheDocument()

  const assessed = await screen.findByRole('region', { name: 'Listings assessed' })
  expect(assessed).toHaveTextContent('4 of 10')
  expect(screen.getByRole('region', { name: 'Open complaints' })).toHaveTextContent('Waiting for a decision')
  expect(await screen.findByRole('link', { name: 'Labone Fitters' })).toHaveAttribute('href', '/mechanics/M05')
  // A withheld count is written in words, never as a number.
  expect(screen.getByText('New sign-ups').nextSibling).toHaveTextContent('fewer than 5')
  expect(calls.some((c) => c.url.includes('status=pending'))).toBe(true)
})

it('says so when nothing is waiting', async () => {
  stubApi(({ url }) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : undefined))
  renderAs('viewer', '/')
  expect(await screen.findByText('Nothing waiting')).toBeInTheDocument()
})
