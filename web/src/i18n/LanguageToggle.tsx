import { useI18n } from './i18nContext'
import type { Lang } from './lang'

// Each language is named in itself, so someone who can't read the current one still finds theirs.
const OPTIONS: { lang: Lang; short: string; name: string }[] = [
  { lang: 'en', short: 'EN', name: 'English' },
  { lang: 'fr', short: 'FR', name: 'Français' },
]

export function LanguageToggle() {
  const { lang, t, setLang } = useI18n()
  return (
    <div className="lang-toggle" role="group" aria-label={t.languageLabel}>
      {OPTIONS.map((o) => (
        <button
          key={o.lang}
          type="button"
          lang={o.lang}
          aria-label={o.name}
          aria-pressed={lang === o.lang}
          onClick={() => setLang(o.lang)}
        >
          {o.short}
        </button>
      ))}
    </div>
  )
}
