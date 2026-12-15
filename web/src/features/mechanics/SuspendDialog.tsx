import { useState } from 'react'
import { useT } from '../../i18n/i18nContext'
import { ConfirmDialog } from './ConfirmDialog'

type Props = {
  name: string
  busy: boolean
  onConfirm: (reason: string) => void
  onCancel: () => void
}

/** Figma H4. "Suspend listing" stays disabled until a reason is entered (Elise's rule). */
export function SuspendDialog({ name, busy, onConfirm, onCancel }: Props) {
  const t = useT()
  const [reason, setReason] = useState('')

  return (
    <ConfirmDialog
      title={t.suspendTitle(name)}
      confirmLabel={t.suspendListing}
      busyLabel={t.suspending}
      busy={busy}
      disabled={!reason.trim()}
      onConfirm={() => onConfirm(reason)}
      onCancel={onCancel}
    >
      <p>{t.suspendBody}</p>
      <label htmlFor="suspend-reason">{t.suspendReason}</label>
      <input id="suspend-reason" value={reason} maxLength={300} onChange={(e) => setReason(e.target.value)} />
    </ConfirmDialog>
  )
}
