import { fireEvent, screen, within } from '@testing-library/react'
import { afterEach, expect, it, vi } from 'vitest'
import { json, usage } from '../../test/fixtures'
import { renderAs, stubApi } from '../../test/renderApp'
import { clearSession } from '../auth/session'

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

it('shows totals and charts, with withheld counts in words (#226)', async () => {
  stubApi(({ url }) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : undefined))
  renderAs('viewer', '/usage')
  expect(await screen.findByText(/no one can be\s+picked out/)).toBeInTheDocument()
  expect(screen.getByText('Drivers').nextSibling).toHaveTextContent('12')

  const models = screen.getByRole('figure', { name: 'Cars by model' })
  fireEvent.click(within(models).getByText('Show as a table'))
  const table = within(models).getByRole('table')
  expect(within(table).getByRole('row', { name: /Toyota Corolla/ })).toHaveTextContent('6')
  expect(within(table).getByRole('row', { name: /Honda CR-V/ })).toHaveTextContent('fewer than 5')
})

it('offers Try again when usage fails to load', async () => {
  stubApi(({ url }) =>
    url.startsWith('/api/v1/admin/usage') ? json(500, { error: { code: 'server_error', message: 'Server error' } }) : undefined,
  )
  renderAs('owner', '/usage')
  expect(await screen.findByRole('alert')).toHaveTextContent('Server error')
  expect(screen.getByRole('button', { name: 'Try again' })).toBeInTheDocument()
})

it('cards lead to the lists behind them; driver names only for Owners', async () => {
  stubApi(({ url }) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : undefined))
  renderAs('owner', '/usage')
  expect(await screen.findByRole('link', { name: /See drivers/ })).toHaveAttribute('href', '/users?role=driver')
  expect(screen.getByRole('link', { name: /See listings/ })).toHaveAttribute('href', '/listings')
  const listings = screen.getByRole('figure', { name: 'Listings by assessment' })
  fireEvent.click(within(listings).getByText('Show as a table'))
  expect(within(listings).getByRole('link', { name: 'Assessed' })).toHaveAttribute('href', '/listings?status=assessed')
  // Weekly driver numbers never open a list of people.
  const weekly = screen.getByRole('figure', { name: 'New drivers per week' })
  expect(within(weekly).queryAllByRole('link')).toHaveLength(0)
})

it('a Reviewer sees driver totals but no link to names', async () => {
  stubApi(({ url }) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : undefined))
  renderAs('reviewer', '/usage')
  await screen.findByRole('link', { name: /See listings/ })
  expect(screen.queryByRole('link', { name: /See drivers/ })).not.toBeInTheDocument()
})
