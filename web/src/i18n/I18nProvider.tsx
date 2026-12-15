import { useCallback, useEffect, useMemo, useState, type ReactNode } from 'react'
import { I18nContext } from './i18nContext'
import { DICTIONARIES, initialLang, LANG_KEY, type Lang } from './lang'

export function I18nProvider({ children }: { children: ReactNode }) {
  const [lang, setLangState] = useState<Lang>(() => initialLang())

  const setLang = useCallback((next: Lang) => {
    localStorage.setItem(LANG_KEY, next)
    setLangState(next)
  }, [])

  // Screen readers and the browser's spell check read the page's language from <html lang>.
  useEffect(() => {
    document.documentElement.lang = lang
  }, [lang])

  const value = useMemo(() => ({ lang, t: DICTIONARIES[lang], setLang }), [lang, setLang])
  return <I18nContext.Provider value={value}>{children}</I18nContext.Provider>
}
