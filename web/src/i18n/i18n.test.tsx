import { fireEvent, render, screen } from '@testing-library/react'
import { afterEach, describe, expect, it, vi } from 'vitest'
import { en } from './en'
import { fr } from './fr'
import { I18nProvider } from './I18nProvider'
import { LanguageToggle } from './LanguageToggle'
import { initialLang, LANG_KEY } from './lang'
import { useT } from './i18nContext'

function Probe() {
  const t = useT()
  return <p>{t.logIn}</p>
}

afterEach(() => {
  localStorage.clear()
  vi.unstubAllGlobals()
})

describe('dictionaries', () => {
  it('has the same keys in English and French', () => {
    expect(Object.keys(fr).sort()).toEqual(Object.keys(en).sort())
  })

  it('has no empty French strings', () => {
    for (const [key, value] of Object.entries(fr)) {
      if (typeof value === 'string') expect(value.trim(), key).not.toBe('')
    }
  })

  it('puts a no-break space before French ? ! : and inside quotes', () => {
    const samples = [fr.forgotPassword, fr.suspendTitle('Kojo'), fr.saveTitleMany(2), fr.healthChecking, fr.neverSet]
    for (const s of samples) {
      expect(s).not.toMatch(/ [?!:;»]/)
      expect(s).not.toMatch(/« /)
    }
  })
})

describe('language choice', () => {
  it('starts in French when the browser prefers French', () => {
    vi.stubGlobal('navigator', { language: 'fr-FR' })
    expect(initialLang()).toBe('fr')
  })

  it('starts in English for any other browser language', () => {
    vi.stubGlobal('navigator', { language: 'de-DE' })
    expect(initialLang()).toBe('en')
  })

  it('keeps a saved choice over the browser language', () => {
    vi.stubGlobal('navigator', { language: 'fr-FR' })
    localStorage.setItem(LANG_KEY, 'en')
    expect(initialLang()).toBe('en')
  })

  it('uses English without a provider', () => {
    render(<Probe />)
    expect(screen.getByText('Log in')).toBeInTheDocument()
  })

  it('switches language, saves it and sets <html lang>', () => {
    render(
      <I18nProvider>
        <LanguageToggle />
        <Probe />
      </I18nProvider>,
    )
    fireEvent.click(screen.getByRole('button', { name: 'Français' }))
    expect(screen.getByText('Se connecter')).toBeInTheDocument()
    expect(localStorage.getItem(LANG_KEY)).toBe('fr')
    expect(document.documentElement.lang).toBe('fr')
    expect(screen.getByRole('button', { name: 'Français' })).toHaveAttribute('aria-pressed', 'true')

    fireEvent.click(screen.getByRole('button', { name: 'English' }))
    expect(screen.getByText('Log in')).toBeInTheDocument()
    expect(document.documentElement.lang).toBe('en')
  })
})
