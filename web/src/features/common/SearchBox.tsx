import { useEffect, useRef, useState } from 'react'
import { useT } from '../../i18n/i18nContext'
import { ToolIcon } from './ToolIcon'

type Props = { label: string; placeholder: string; value: string; onSearch: (q: string) => void; id: string }

/** A search field that searches as you type (after a short pause), with a clear button. */
export function SearchBox({ label, placeholder, value, onSearch, id }: Props) {
  const t = useT()
  const [draft, setDraft] = useState(value)
  const [synced, setSynced] = useState(value)
  if (value !== synced) {
    // The search was changed from outside (e.g. the address): show it.
    setSynced(value)
    setDraft(value)
  }
  // The latest callback, so a parent re-render doesn't restart the pause.
  const latest = useRef(onSearch)
  useEffect(() => {
    latest.current = onSearch
  })
  useEffect(() => {
    if (draft.trim() === value.trim()) return
    const timer = setTimeout(() => latest.current(draft.trim()), 300)
    return () => clearTimeout(timer)
  }, [draft, value])

  return (
    <div className="search-box" role="search">
      <label htmlFor={id} className="visually-hidden">
        {label}
      </label>
      <ToolIcon name="search" />
      <input
        id={id}
        type="search"
        placeholder={placeholder}
        value={draft}
        maxLength={80}
        onChange={(e) => setDraft(e.target.value)}
      />
      {draft && (
        <button
          type="button"
          className="search-clear"
          aria-label={t.clear}
          onClick={() => {
            setDraft('')
            onSearch('')
          }}
        >
          ×
        </button>
      )}
    </div>
  )
}
