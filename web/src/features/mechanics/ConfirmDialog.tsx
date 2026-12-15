import { useEffect, useRef, type ReactNode } from 'react'
import { useT } from '../../i18n/i18nContext'

type Props = {
  title: string
  children: ReactNode
  confirmLabel: string
  busyLabel: string
  busy: boolean
  disabled?: boolean
  onConfirm: () => void
  onCancel: () => void
}

/**
 * Confirms an action that changes what drivers see (save, suspend, lift suspension).
 * Cancel gets focus first, so pressing Enter by habit never confirms.
 */
export function ConfirmDialog({ title, children, confirmLabel, busyLabel, busy, disabled, onConfirm, onCancel }: Props) {
  const t = useT()
  const cancelRef = useRef<HTMLButtonElement>(null)

  useEffect(() => {
    cancelRef.current?.focus()
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && !busy && onCancel()
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [busy, onCancel])

  return (
    <div className="overlay">
      <div role="dialog" aria-modal="true" aria-labelledby="confirm-title" className="dialog">
        <h2 id="confirm-title">{title}</h2>
        {children}
        <div className="actions">
          <button type="button" disabled={disabled || busy} onClick={onConfirm}>
            {busy ? busyLabel : confirmLabel}
          </button>
          <button type="button" className="secondary" ref={cancelRef} disabled={busy} onClick={onCancel}>
            {t.cancel}
          </button>
        </div>
      </div>
    </div>
  )
}
