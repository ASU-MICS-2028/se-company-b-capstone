import { useState } from 'react'
import { ConfirmDialog } from './ConfirmDialog'

type Props = {
  name: string
  busy: boolean
  onConfirm: (reason: string) => void
  onCancel: () => void
}

/** Figma H4. "Suspend listing" stays disabled until a reason is entered (Elise's rule). */
export function SuspendDialog({ name, busy, onConfirm, onCancel }: Props) {
  const [reason, setReason] = useState('')

  return (
    <ConfirmDialog
      title={`Suspend ${name}?`}
      confirmLabel="Suspend listing"
      busyLabel="Suspending…"
      busy={busy}
      disabled={!reason.trim()}
      onConfirm={() => onConfirm(reason)}
      onCancel={onCancel}
    >
      <p>
        They disappear from search at once, and their profile link stops working for drivers. You can lift the
        suspension later.
      </p>
      <label htmlFor="suspend-reason">Reason (shown to the mechanic, not to drivers)</label>
      <input id="suspend-reason" value={reason} maxLength={300} onChange={(e) => setReason(e.target.value)} />
    </ConfirmDialog>
  )
}
