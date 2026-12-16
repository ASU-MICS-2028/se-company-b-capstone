import { fireEvent, render, screen, within } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { AppRoutes } from '../../app/AppRoutes'
import { today } from '../../domain/assessment'
import type { AdminMechanic } from '../../domain/types'
import { json, mechanic } from '../../test/fixtures'
import { AuthProvider } from '../auth/AuthProvider'
import { clearSession, saveSession } from '../auth/session'

type Call = { url: string; method: string; body: unknown }

/** Fake API for one listing. PUTs answer with `afterSave` (or the same listing). */
function stubApi(listing: AdminMechanic, afterSave: (body: unknown) => AdminMechanic | Promise<Response> = () => listing) {
  const calls: Call[] = []
  let current = listing
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string, init: RequestInit = {}) => {
      const method = init.method ?? 'GET'
      const body = init.body ? JSON.parse(init.body as string) : undefined
      calls.push({ url, method, body })
      if (url === '/api/health') return json(200, { status: 'ok', version: 'test', db: 'ok' })
      if (method === 'PUT' && url.endsWith('/assessment')) {
        const result = afterSave(body)
        if (result instanceof Promise) return result
        current = result
        return json(200, current)
      }
      if (method === 'PUT' && url.endsWith('/availability')) return json(200, {})
      return json(200, current)
    }),
  )
  return calls
}

const puts = (calls: Call[]) => calls.filter((c) => c.method === 'PUT')

function renderDetail(id = 'M01') {
  render(
    <AuthProvider>
      <MemoryRouter initialEntries={[`/mechanics/${id}`]}>
        <AppRoutes />
      </MemoryRouter>
    </AuthProvider>,
  )
}

const saveButton = () => screen.getByRole('button', { name: 'Save assessment' })
const card = (name: string) => screen.getByRole('group', { name })
const confirmIn = (name: string | RegExp, button: string) =>
  within(screen.getByRole('dialog', { name })).getByRole('button', { name: button })

function openSuspend() {
  fireEvent.click(screen.getByRole('button', { name: 'More actions' }))
  fireEvent.click(screen.getByRole('menuitem', { name: 'Suspend listing…' }))
}

beforeEach(() => {
  saveSession({
    token: 'admin-token',
    user: { id: 1, full_name: 'Efua Admin', email: 'efua@example.com', phone: null, role: 'admin' },
    expiresAt: Date.now() + 60_000,
  })
})

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
})

describe('listing detail and assessment (US-12)', () => {
  it('shows each service, availability and history; Save starts disabled', async () => {
    stubApi(
      mechanic({
        history: [
          {
            field: 'services.brake_service.verification',
            old_value: 'pending',
            new_value: 'assessed',
            actor_id: 1,
            changed_at: '2026-11-15T09:00:00Z',
          },
        ],
      }),
    )
    renderDetail()

    expect(await screen.findByRole('heading', { name: /Kojo Auto Works/ })).toBeInTheDocument()
    expect(within(card('Brake service')).getByLabelText('Assessed')).toBeChecked()
    expect(within(card('Diagnostics')).getByLabelText('Self-reported')).toBeChecked()
    expect(screen.getByText('Brake service: Pending → Assessed')).toBeInTheDocument()
    expect(screen.getByText(/15 Nov 2026 · You/)).toBeInTheDocument()
    expect(saveButton()).toBeDisabled()
  })

  it('labels anonymised audit entries and omits their values', async () => {
    stubApi(mechanic({
      history: [{
        field: 'services.brake_service.verification',
        old_value: null,
        new_value: null,
        actor_id: null,
        actor_deleted: true,
        changed_at: '2026-11-15T09:00:00Z',
      }],
    }))
    renderDetail()

    expect(await screen.findByText(/15 Nov 2026 · Deleted account/)).toBeInTheDocument()
    expect(screen.getByText('Change details removed')).toBeInTheDocument()
  })

  it('marking a service Assessed needs an assessor before Save is enabled', async () => {
    const calls = stubApi(mechanic(), (body) => mechanic({ assessment_basis: (body as { assessment_basis: string }).assessment_basis }))
    renderDetail()
    const diagnostics = card(await screen.findByText('Diagnostics').then(() => 'Diagnostics'))

    fireEvent.click(within(diagnostics).getByLabelText('Assessed'))
    expect(within(diagnostics).getByLabelText('Date')).toHaveValue(today())
    expect(within(diagnostics).getByText(/Assessor and date are required/)).toBeInTheDocument()
    expect(saveButton()).toBeDisabled()

    fireEvent.change(within(diagnostics).getByLabelText('Assessor'), { target: { value: 'Efua Owusu' } })
    fireEvent.change(within(diagnostics).getByLabelText('Basis'), { target: { value: 'Diagnosed a test car' } })
    expect(within(diagnostics).queryByText(/Assessor and date are required/)).not.toBeInTheDocument()
    expect(saveButton()).toBeEnabled()

    fireEvent.click(saveButton())
    // Nothing is sent until the admin confirms the summary.
    const dialog = screen.getByRole('dialog', { name: 'Mark Diagnostics as Assessed?' })
    expect(within(dialog).getByText(/Diagnostics: Assessed by Efua Owusu/)).toBeInTheDocument()
    expect(puts(calls)).toHaveLength(0)
    fireEvent.click(within(dialog).getByRole('button', { name: 'Save assessment' }))

    expect(await screen.findByText('Saved. Diagnostics is now Assessed.')).toBeInTheDocument()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    const [put] = puts(calls)
    expect(put.url).toBe('/api/v1/admin/mechanics/M01/assessment')
    expect(put.body).toEqual({
      assessment_status: 'assessed',
      assessor: 'Efua Owusu',
      assessed_on: today(),
      assessment_basis: 'Diagnosed a test car',
      services: [
        {
          category: 'diagnostics',
          verification: 'assessed',
          assessor: 'Efua Owusu',
          assessed_on: today(),
          basis: 'Diagnosed a test car',
        },
      ],
    })
  })

  it('a future date keeps Save disabled with a message', async () => {
    stubApi(mechanic())
    renderDetail()
    await screen.findByText('Diagnostics')
    const diagnostics = card('Diagnostics')
    fireEvent.click(within(diagnostics).getByLabelText('Assessed'))
    fireEvent.change(within(diagnostics).getByLabelText('Assessor'), { target: { value: 'Efua' } })
    fireEvent.change(within(diagnostics).getByLabelText('Date'), { target: { value: '2999-01-01' } })
    expect(within(diagnostics).getByText("The assessment date can't be in the future.")).toBeInTheDocument()
    expect(saveButton()).toBeDisabled()
  })

  it('Discard changes appears only with edits and puts every service back', async () => {
    stubApi(mechanic())
    renderDetail()
    await screen.findByText('Diagnostics')
    expect(screen.queryByRole('button', { name: 'Discard changes' })).not.toBeInTheDocument()
    fireEvent.click(within(card('Diagnostics')).getByLabelText('Pending'))
    fireEvent.click(screen.getByRole('button', { name: 'Discard changes' }))
    expect(within(card('Diagnostics')).getByLabelText('Self-reported')).toBeChecked()
    expect(saveButton()).toBeDisabled()
  })

  it('shows the API message when a save is refused', async () => {
    stubApi(mechanic(), () => json(400, { error: { code: 'future_date', message: 'Assessment date cannot be in the future' } }))
    renderDetail()
    await screen.findByText('Diagnostics')
    fireEvent.click(within(card('Diagnostics')).getByLabelText('Pending'))
    fireEvent.click(saveButton())
    fireEvent.click(confirmIn('Mark Diagnostics as Pending?', 'Save assessment'))
    expect(await screen.findByRole('alert')).toHaveTextContent('Assessment date cannot be in the future')
  })
})

describe('suspend (Figma H4)', () => {
  it('needs a reason, then suspends and shows the banner', async () => {
    const calls = stubApi(mechanic(), (body) =>
      mechanic({ assessment_status: 'suspended', suspension_reason: (body as { suspension_reason: string }).suspension_reason }),
    )
    renderDetail()
    await screen.findByText('Diagnostics')
    expect(screen.queryByRole('button', { name: /Suspend/ })).not.toBeInTheDocument() // tucked in the menu
    openSuspend()

    const dialog = screen.getByRole('dialog', { name: 'Suspend Kojo Auto Works?' })
    const confirm = within(dialog).getByRole('button', { name: 'Suspend listing' })
    expect(confirm).toBeDisabled()
    fireEvent.change(within(dialog).getByLabelText(/Reason/), { target: { value: '   ' } })
    expect(confirm).toBeDisabled()
    fireEvent.change(within(dialog).getByLabelText(/Reason/), { target: { value: 'Complaint #C-005 under review' } })
    fireEvent.click(confirm)

    expect(await screen.findByText('Kojo Auto Works is suspended and hidden from search.')).toBeInTheDocument()
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(screen.getByText(/Complaint #C-005 under review/)).toBeInTheDocument()
    expect(puts(calls)[0].body).toEqual({
      assessment_status: 'suspended',
      suspension_reason: 'Complaint #C-005 under review',
    })
  })

  it('Cancel closes the dialog without saving', async () => {
    const calls = stubApi(mechanic())
    renderDetail()
    await screen.findByText('Diagnostics')
    openSuspend()
    fireEvent.click(within(screen.getByRole('dialog')).getByRole('button', { name: 'Cancel' }))
    expect(screen.queryByRole('dialog')).not.toBeInTheDocument()
    expect(puts(calls)).toHaveLength(0)
  })

  it('lifting a suspension restores the status from the services', async () => {
    const calls = stubApi(mechanic({ assessment_status: 'suspended', suspension_reason: 'Complaint upheld' }), () => mechanic())
    renderDetail()
    fireEvent.click(await screen.findByRole('button', { name: 'Lift suspension' }))
    expect(puts(calls)).toHaveLength(0)
    fireEvent.click(confirmIn('Lift the suspension on Kojo Auto Works?', 'Lift suspension'))
    expect(await screen.findByText('Kojo Auto Works is back in search.')).toBeInTheDocument()
    expect(puts(calls)[0].body).toMatchObject({ assessment_status: 'assessed' })
  })
})

it('updates availability for the mechanic (US-13)', async () => {
  const calls = stubApi(mechanic())
  renderDetail()
  const update = await screen.findByRole('button', { name: 'Update availability' })
  expect(update).toBeDisabled() // nothing changed yet
  fireEvent.click(screen.getByLabelText('Busy'))
  fireEvent.click(update)
  expect(await screen.findByText(/Availability updated/)).toBeInTheDocument()
  const put = puts(calls).find((c) => c.url.endsWith('/availability'))
  expect(put).toEqual({ url: '/api/v1/mechanics/M01/availability', method: 'PUT', body: { status: 'busy' } })
})

it('an unknown listing says so', async () => {
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string) =>
      url === '/api/health'
        ? json(200, { status: 'ok', version: 'test', db: 'ok' })
        : json(404, { error: { code: 'not_found', message: 'Mechanic not found' } }),
    ),
  )
  renderDetail('M99')
  expect(await screen.findByRole('alert')).toHaveTextContent('This listing does not exist.')
})
