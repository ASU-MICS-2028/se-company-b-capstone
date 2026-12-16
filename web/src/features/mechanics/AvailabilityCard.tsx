import { useState } from 'react'
import { formatDate } from '../../domain/mechanics'
import type { Availability } from '../../domain/types'
import { ToolIcon } from '../common/ToolIcon'

type Reported = 'available' | 'busy' | 'unavailable'
const OPTIONS: { value: Reported; label: string }[] = [
  { value: 'available', label: 'Available' },
  { value: 'busy', label: 'Busy' },
  { value: 'unavailable', label: 'Unavailable' },
]

type Props = {
  readOnly?: boolean // a Viewer sees the status but can't change it (#226)
  availability: Availability
  busy: boolean
  onUpdate: (status: Reported) => void
}

function lastSet(reportedAt: string | null): string {
  if (!reportedAt) return 'Never set. Drivers see "Availability unknown".'
  const time = new Date(reportedAt).toLocaleTimeString('en-GB', {
    hour: '2-digit',
    minute: '2-digit',
    timeZone: 'UTC',
  })
  return `Last set on ${formatDate(reportedAt.slice(0, 10))}, ${time}. Drivers see the time it was set.`
}

/** US-13: the admin updates availability for the mechanic when they ask (Figma H2). */
export function AvailabilityCard({ availability, busy, onUpdate, readOnly = false }: Props) {
  const [choice, setChoice] = useState<Reported | null>(availability.reported_status)
  const changed = choice !== null && choice !== availability.reported_status

  return (
    <section className="side-card" aria-labelledby="availability-title">
      <h2 id="availability-title">Availability</h2>
      {!readOnly && <p className="muted small">Update it for the mechanic when they ask you to.</p>}
      <div className="option-list" role="radiogroup" aria-label="Availability">
        {OPTIONS.map((o) => (
          <label key={o.value} className={choice === o.value ? 'selected' : undefined}>
            <input
              type="radio"
              name="availability"
              value={o.value}
              checked={choice === o.value}
              disabled={readOnly}
              onChange={() => setChoice(o.value)}
            />
            {o.label}
          </label>
        ))}
      </div>
      {!readOnly && (
        <button type="button" className="secondary" disabled={!changed || busy} onClick={() => choice && onUpdate(choice)}>
          <ToolIcon name={busy ? 'gear' : 'gauge'} />
          {busy ? 'Updating…' : 'Update availability'}
        </button>
      )}
      <p className="muted small">{lastSet(availability.reported_at)}</p>
    </section>
  )
}
