import { en, type Messages } from './en'
import { fr } from './fr'

export type Lang = 'en' | 'fr'

export const LANG_KEY = 'autocare.lang'
export const DICTIONARIES: Record<Lang, Messages> = { en, fr }

/** A saved choice wins; otherwise French for a French browser, English for anything else. */
export function initialLang(): Lang {
  const saved = localStorage.getItem(LANG_KEY)
  if (saved === 'en' || saved === 'fr') return saved
  return navigator.language?.toLowerCase().startsWith('fr') ? 'fr' : 'en'
}
