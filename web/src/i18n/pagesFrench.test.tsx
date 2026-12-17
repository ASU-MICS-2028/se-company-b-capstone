import { fireEvent, render, screen } from '@testing-library/react'
import { MemoryRouter } from 'react-router'
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { AppRoutes } from '../app/AppRoutes'
import { AuthProvider } from '../features/auth/AuthProvider'
import { clearSession, saveSession } from '../features/auth/session'
import { json, mechanic, page, usage } from '../test/fixtures'
import { I18nProvider } from './I18nProvider'
import { LANG_KEY } from './lang'

const NBSP = '\u00a0'

function stubApi(answer: (url: string) => Promise<Response>) {
  vi.stubGlobal(
    'fetch',
    vi.fn((url: string) => (url === '/api/health' ? json(200, { status: 'ok', version: 'test', db: 'ok' }) : answer(url))),
  )
}

function renderApp(path: string) {
  render(
    <I18nProvider>
      <AuthProvider>
        <MemoryRouter initialEntries={[path]}>
          <AppRoutes />
        </MemoryRouter>
      </AuthProvider>
    </I18nProvider>,
  )
}

const signIn = () =>
  saveSession({
    token: 'admin-token',
    user: { id: 1, full_name: 'Kofi Admin', email: 'kofi@example.com', phone: null, role: 'admin' },
    expiresAt: Date.now() + 60_000,
  })

beforeEach(() => localStorage.setItem(LANG_KEY, 'fr'))

afterEach(() => {
  vi.unstubAllGlobals()
  clearSession()
  localStorage.clear()
})

describe('admin console in French', () => {
  it('shows the log-in page in French and explains a wrong password', async () => {
    stubApi(() => json(401, { error: { code: 'invalid_credentials', message: 'Invalid credentials' } }))
    renderApp('/login')

    expect(screen.getByRole('heading', { name: 'Connexion du personnel' })).toBeInTheDocument()
    fireEvent.change(screen.getByLabelText('E-mail professionnel'), { target: { value: 'kofi@example.com' } })
    fireEvent.change(screen.getByLabelText('Mot de passe'), { target: { value: 'wrong' } })
    fireEvent.click(screen.getByRole('button', { name: 'Se connecter' }))

    expect(await screen.findByRole('alert')).toHaveTextContent('Cet e-mail et ce mot de passe ne correspondent')
  })

  it('can switch to English from the log-in page', () => {
    stubApi(() => json(200, {}))
    renderApp('/login')
    fireEvent.click(screen.getByRole('button', { name: 'English' }))
    expect(screen.getByRole('heading', { name: 'Staff log in' })).toBeInTheDocument()
  })

  it('shows the listings in French', async () => {
    signIn()
    stubApi(() => json(200, page([mechanic(), mechanic({ id: 'M02', is_demo: false, name: 'Osu Garage' })])))
    renderApp('/listings')

    expect(await screen.findByRole('heading', { name: 'Fiches des mécaniciens' })).toBeInTheDocument()
    expect(screen.getByText('2 fiches')).toBeInTheDocument()
    expect(screen.getAllByText('Évalué par Nkenten').length).toBeGreaterThan(0)
    expect(screen.getAllByText('Visible dans la recherche').length).toBe(2)
    expect(screen.getAllByText('Disponible').length).toBe(2) // one word per row; details in the quick view
    expect(screen.getByText('DÉMO')).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'Se déconnecter' })).toBeInTheDocument()
  })

  it('counts a single listing in the singular', async () => {
    signIn()
    stubApi(() => json(200, page([mechanic()])))
    renderApp('/listings')
    expect(await screen.findByText('1 fiche')).toBeInTheDocument()
  })

  it('translates a server error by its code', async () => {
    signIn()
    stubApi(() => json(403, { error: { code: 'forbidden', message: "You don't have access to this" } }))
    renderApp('/listings')
    expect(await screen.findByRole('alert')).toHaveTextContent("Vous n'avez pas accès à cette page.")
  })

  it('shows the detail page and suspend dialog in French', async () => {
    signIn()
    stubApi(() => json(200, mechanic()))
    renderApp('/mechanics/M01')

    expect(await screen.findByRole('heading', { name: 'Évaluation par service' })).toBeInTheDocument()
    expect(screen.getByText('Contrôle et réparation des freins')).toBeInTheDocument() // brake_service
    expect(screen.getByText(/intervient dans un rayon de 10 km/)).toBeInTheDocument()

    fireEvent.click(screen.getByRole('button', { name: "Plus d'actions" }))
    fireEvent.click(screen.getByRole('menuitem', { name: 'Suspendre la fiche…' }))

    expect(screen.getByRole('heading', { name: `Suspendre Kojo Auto Works${NBSP}?` })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'Suspendre la fiche' })).toBeDisabled()
    expect(screen.getByRole('button', { name: 'Annuler' })).toHaveFocus()
  })

  it('shows the new Overview, Usage and Staff pages in French (#226)', async () => {
    signIn()
    stubApi((url) => (url.startsWith('/api/v1/admin/usage') ? json(200, usage()) : url === '/api/v1/admin/staff' ? json(200, []) : json(200, page([]))))
    renderApp('/')
    expect(await screen.findByRole('region', { name: 'Fiches évaluées' })).toHaveTextContent('sur 10')
    expect(screen.getByRole('heading', { name: /^(Bonjour|Bon après-midi|Bonsoir), Kofi$/ })).toBeInTheDocument()
    expect(screen.getByText('Rien en attente')).toBeInTheDocument()
    expect(screen.getByText('Nouvelles inscriptions').nextSibling).toHaveTextContent('moins de 5')

    fireEvent.click(screen.getByRole('link', { name: 'Utilisation' }))
    expect(await screen.findByRole('heading', { name: 'Utilisation' })).toBeInTheDocument()
    expect(screen.getByRole('figure', { name: 'Véhicules par modèle' })).toBeInTheDocument()

    fireEvent.click(screen.getByRole('link', { name: 'Personnel' }))
    expect(await screen.findByRole('heading', { name: 'Personnel' })).toBeInTheDocument()
    expect(screen.getByRole('button', { name: 'Ajouter du personnel' })).toBeInTheDocument()
  })
})
