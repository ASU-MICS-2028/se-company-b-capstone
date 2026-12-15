import { createContext, useContext } from 'react'
import { en, type Messages } from './en'
import type { Lang } from './lang'

export type I18n = { lang: Lang; t: Messages; setLang: (lang: Lang) => void }

// Without a provider (most unit tests) the console is in English.
export const I18nContext = createContext<I18n>({ lang: 'en', t: en, setLang: () => {} })

export const useI18n = () => useContext(I18nContext)
/** The strings for the current language: `const t = useT(); t.logIn`. */
export const useT = () => useContext(I18nContext).t
