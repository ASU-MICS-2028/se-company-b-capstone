import { fireEvent, screen, within } from '@testing-library/react'
import { afterEach, expect, it, vi } from 'vitest'
import { json } from '../../test/fixtures'
import { renderAs, stubApi } from '../../test/renderApp'
import { clearSession } from '../auth/session'

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

const ME = { id: 1, full_name: 'Efua Mensah', email: 'efua@nkenten.example', role: 'owner', status: 'active', last_sign_in_at: null }
const KOFI = { id: 9, full_name: 'Kofi Asante', email: 'kofi@nkenten.example', role: 'reviewer', status: 'invited', last_sign_in_at: null }
const CODE = { code: 'K7QM-2XWD-9HNP', expires_at: '2026-12-22T10:00:00Z' }

it('issues a staff account and shows the one-time code (#226)', async () => {
  const calls = stubApi(({ url, method }) => {
    if (url === '/api/v1/admin/staff' && method === 'GET') return json(200, [ME])
    if (url === '/api/v1/admin/staff' && method === 'POST') return json(201, { staff: KOFI, invite: CODE })
  })
  renderAs('owner', '/staff')
  expect(await screen.findByRole('rowheader', { name: /Efua Mensah/ })).toHaveTextContent('(you)')

  fireEvent.click(screen.getByRole('button', { name: 'Add staff' }))
  const create = screen.getByRole('button', { name: 'Create account' })
  expect(create).toBeDisabled()
  fireEvent.change(screen.getByLabelText('Full name'), { target: { value: 'Kofi Asante' } })
  fireEvent.change(screen.getByLabelText('Work email'), { target: { value: 'kofi@nkenten' } })
  expect(screen.getByText('Enter a full email address, e.g. kofi@nkenten.com.')).toBeInTheDocument()
  fireEvent.change(screen.getByLabelText('Work email'), { target: { value: 'kofi@nkenten.example' } })
  expect(create).toBeDisabled() // no role yet
  fireEvent.click(screen.getByRole('radio', { name: /Reviewer/ }))
  expect(create).toBeEnabled()
  fireEvent.click(create)

  const card = await screen.findByRole('region', { name: 'Sign-in code for Kofi Asante' })
  expect(within(card).getByText('K7QM-2XWD-9HNP')).toBeInTheDocument()
  expect(calls.find((c) => c.method === 'POST')?.body).toEqual({
    full_name: 'Kofi Asante',
    email: 'kofi@nkenten.example',
    role: 'reviewer',
  })
})

it('removes access only after a confirm, and never offers it for yourself', async () => {
  const calls = stubApi(({ url, method }) => {
    if (url === '/api/v1/admin/staff' && method === 'GET') return json(200, [ME, { ...KOFI, status: 'active' }])
    if (method === 'DELETE') return Promise.resolve({ ok: true, status: 204, json: () => Promise.resolve(null) } as Response)
  })
  renderAs('owner', '/staff')
  const kofi = (await screen.findByRole('rowheader', { name: /Kofi Asante/ })).closest('tr')!
  const me = screen.getByRole('rowheader', { name: /Efua Mensah/ }).closest('tr')!
  expect(within(me).queryByRole('button', { name: 'More actions' })).not.toBeInTheDocument()

  fireEvent.click(within(kofi).getByRole('button', { name: 'More actions' }))
  fireEvent.click(screen.getByRole('menuitem', { name: 'Remove access' }))
  const dialog = screen.getByRole('dialog', { name: "Remove Kofi Asante's access?" })
  expect(within(dialog).getByRole('button', { name: 'Cancel' })).toHaveFocus()
  fireEvent.click(within(dialog).getByRole('button', { name: 'Remove access' }))
  expect(await screen.findByText('Kofi Asante can no longer use the console.')).toBeInTheDocument()
  expect(calls.some((c) => c.method === 'DELETE' && c.url === '/api/v1/admin/staff/9')).toBe(true)
})

it('shows the server message when a change is refused (last Owner)', async () => {
  stubApi(({ url, method }) => {
    if (url === '/api/v1/admin/staff' && method === 'GET') return json(200, [ME])
    if (method === 'PATCH') return json(409, { error: { code: 'last_owner', message: 'Keep at least one Owner' } })
  })
  renderAs('owner', '/staff')
  fireEvent.change(await screen.findByLabelText('Role for Efua Mensah'), { target: { value: 'viewer' } })
  expect(await screen.findByRole('alert')).toHaveTextContent('Keep at least one Owner')
})
