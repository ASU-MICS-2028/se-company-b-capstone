import { fireEvent, screen } from '@testing-library/react'
import { afterEach, expect, it, vi } from 'vitest'
import { json, page } from '../../test/fixtures'
import { renderAs, stubApi } from '../../test/renderApp'
import { clearSession } from '../auth/session'

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

const AMA = {
  id: 4,
  full_name: 'Ama Mensah',
  role: 'driver',
  staff_role: null,
  email: 'a***@example.com',
  phone: '+233 24 *** 4567',
  joined_at: '2026-12-01T08:00:00Z',
  last_sign_in_at: null,
  vehicles: 1,
  services_logged: 3,
}

it('lists users with masked contact details, and searches by exact email or phone (#226)', async () => {
  const calls = stubApi(({ url }) => (url.startsWith('/api/v1/admin/users') ? json(200, page([AMA])) : undefined))
  renderAs('owner', '/users')
  expect(await screen.findByRole('rowheader', { name: 'Ama Mensah' })).toBeInTheDocument()
  expect(screen.getByText('a***@example.com')).toBeInTheDocument()
  expect(screen.getByText('+233 24 *** 4567')).toBeInTheDocument()
  expect(screen.getByText('Not yet')).toBeInTheDocument()

  const find = screen.getByRole('button', { name: 'Find' })
  expect(find).toBeDisabled()
  fireEvent.change(screen.getByLabelText('Find by exact email or phone'), { target: { value: ' 024 123 4567 ' } })
  fireEvent.click(find)
  await screen.findByRole('button', { name: 'Clear' })
  expect(calls.at(-1)?.url).toContain('q=024+123+4567')

  fireEvent.change(screen.getByLabelText('Show'), { target: { value: 'driver' } })
  await screen.findByRole('rowheader', { name: 'Ama Mensah' })
  expect(calls.at(-1)?.url).toContain('role=driver')
})

it('explains an empty search', async () => {
  stubApi(({ url }) => (url.includes('q=') ? json(200, page([])) : json(200, page([AMA]))))
  renderAs('owner', '/users')
  await screen.findByRole('rowheader', { name: 'Ama Mensah' })
  fireEvent.change(screen.getByLabelText('Find by exact email or phone'), { target: { value: 'ama' } })
  fireEvent.click(screen.getByRole('button', { name: 'Find' }))
  expect(await screen.findByText('No one with that email or phone')).toBeInTheDocument()
})
