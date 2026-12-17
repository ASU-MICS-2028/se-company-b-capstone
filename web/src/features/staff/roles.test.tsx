import { fireEvent, screen, waitFor, within } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { canChange, isOwner, showCount, staffRole } from '../../domain/roles'
import { json, mechanic, page, usage } from '../../test/fixtures'
import { renderAs, stubApi } from '../../test/renderApp'
import { clearSession } from '../auth/session'

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

const admin = (staff_role?: 'owner' | 'reviewer' | 'viewer' | null) =>
  ({ id: 1, full_name: 'A', email: null, phone: null, role: 'admin', staff_role }) as const

describe('role rules (#226)', () => {
  it('treats admins from before staff roles as Owners', () => {
    expect(staffRole(admin(undefined))).toBe('owner')
    expect(isOwner(admin(null))).toBe(true)
  })
  it('lets Owners and Reviewers change things, but not Viewers', () => {
    expect(canChange(admin('owner'))).toBe(true)
    expect(canChange(admin('reviewer'))).toBe(true)
    expect(canChange(admin('viewer'))).toBe(false)
    expect(canChange({ ...admin('owner'), role: 'driver' })).toBe(false)
  })
  it('writes withheld counts in words', () => {
    expect(showCount(null)).toBe('fewer than 5')
    expect(showCount(1200)).toBe('1,200')
  })
})

describe('the sidebar shows what each role can use', () => {
  it.each([
    ['owner', ['Overview', 'Listings', 'Complaints', 'Usage', 'Assistant usage', 'Users', 'Staff']],
    ['reviewer', ['Overview', 'Listings', 'Complaints', 'Usage', 'Assistant usage']],
    ['viewer', ['Overview', 'Listings', 'Complaints', 'Usage', 'Assistant usage']],
  ] as const)('%s', async (role, items) => {
    stubApi(({ url }) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : undefined))
    renderAs(role, '/')
    const nav = await screen.findByRole('navigation', { name: 'Admin' })
    expect(within(nav).getAllByRole('link').map((a) => a.textContent)).toEqual(items)
  })

  it('sends a Reviewer who opens /users back to the Overview', async () => {
    stubApi(({ url }) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : undefined))
    renderAs('reviewer', '/users')
    expect(await screen.findByRole('heading', { name: /Efua$/ })).toBeInTheDocument()
  })
})

describe('a Viewer can look but not change', () => {
  it('sees the view-only note and no Add a mechanic button', async () => {
    stubApi(({ url }) => (url.startsWith('/api/v1/admin/mechanics') ? json(200, page([mechanic()])) : undefined))
    renderAs('viewer', '/listings')
    expect(await screen.findByRole('note')).toHaveTextContent('You have view-only access.')
    expect(await screen.findByRole('heading', { name: 'Mechanic listings' })).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: 'Add a mechanic' })).not.toBeInTheDocument()
  })

  it('sees a listing without Save, Suspend or availability changes', async () => {
    stubApi(({ url }) => (url === '/api/v1/admin/mechanics/M01' ? json(200, mechanic()) : undefined))
    renderAs('viewer', '/mechanics/M01')
    expect(await screen.findByRole('heading', { name: 'Assessment by service' })).toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Save assessment' })).not.toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'More actions' })).not.toBeInTheDocument()
    expect(screen.queryByRole('button', { name: 'Update availability' })).not.toBeInTheDocument()
  })

  it('a Reviewer still gets the Save button and the menu', async () => {
    stubApi(({ url }) => (url === '/api/v1/admin/mechanics/M01' ? json(200, mechanic()) : undefined))
    renderAs('reviewer', '/mechanics/M01')
    expect(await screen.findByRole('button', { name: 'Save assessment' })).toBeInTheDocument()
    fireEvent.click(screen.getByRole('button', { name: 'More actions' }))
    expect(screen.getByRole('menuitem', { name: 'Suspend listing…' })).toBeInTheDocument()
  })
})

describe('listings filter in the address', () => {
  it('opens already filtered from a link like /listings?status=assessed', async () => {
    const calls = stubApi(({ url }) => (url.startsWith('/api/v1/admin/mechanics') ? json(200, page([mechanic()])) : undefined))
    renderAs('owner', '/listings?status=assessed')
    expect(await screen.findByRole('button', { name: /^Assessed/ })).toHaveAttribute('aria-pressed', 'true')
    await screen.findByText('Kojo Auto Works')
    expect(calls.some((c) => c.url === '/api/v1/admin/mechanics?page=1&page_size=10&status=assessed')).toBe(true)
    expect(screen.getByText(/services?, \d+ assessed/)).toBeInTheDocument() // short summary under the name
  })
})

describe('search and pages (#226 follow-up)', () => {
  it('searches listings as you type and shows where you are', async () => {
    const calls = stubApi(({ url }) => (url.startsWith('/api/v1/admin/mechanics') ? json(200, page([mechanic()], 23)) : undefined))
    renderAs('owner', '/listings')
    expect(await screen.findByText('Showing 1–10 of 23')).toBeInTheDocument()
    fireEvent.change(screen.getByLabelText('Search listings'), { target: { value: 'kojo' } })
    await waitFor(() => expect(calls.some((c) => c.url.includes('q=kojo'))).toBe(true))
    expect(calls.find((c) => c.url.includes('q=kojo'))?.url).toContain('page=1')
  })

  it('searches the complaints page too', async () => {
    const calls = stubApi(({ url }) => (url.startsWith('/api/v1/admin/mechanics') ? json(200, page([mechanic()])) : undefined))
    renderAs('reviewer', '/complaints')
    fireEvent.change(await screen.findByLabelText('Search listings'), { target: { value: 'osu' } })
    await waitFor(() => expect(calls.some((c) => c.url.includes('q=osu'))).toBe(true))
  })

  it('Usage loads the chosen period', async () => {
    const calls = stubApi(({ url }) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : undefined))
    renderAs('viewer', '/usage')
    await screen.findByText(/From the week of/)
    expect(calls.some((c) => c.url === '/api/v1/admin/usage?weeks=8')).toBe(true)
    fireEvent.click(screen.getByRole('button', { name: 'Last 12 weeks' }))
    await waitFor(() => expect(calls.some((c) => c.url === '/api/v1/admin/usage?weeks=12')).toBe(true))
    fireEvent.change(screen.getByLabelText('From'), { target: { value: '2026-11-01' } })
    await waitFor(() => expect(calls.some((c) => c.url === '/api/v1/admin/usage?since=2026-11-01')).toBe(true))
  })
})
