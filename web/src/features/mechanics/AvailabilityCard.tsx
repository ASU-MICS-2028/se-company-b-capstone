import { useState } from 'react'
import { formatDate } from '../../domain/mechanics'
import type { Availability } from '../../domain/types'
import type { Messages } from '../../i18n/en'
import { useT } from '../../i18n/i18nContext'

type Reported = 'available' | 'busy' | 'unavailable'
const OPTIONS: Reported[] = ['available', 'busy', 'unavailable']

type Props = {
  availability: Availability
  busy: boolean
  onUpdate: (status: Reported) => void
}

function lastSet(reportedAt: string | null, t: Messages): string {
  if (!reportedAt) return t.neverSet
  const time = new Date(reportedAt).toLocaleTimeString(t.locale, {
    hour: '2-digit',
    minute: '2-digit',
    timeZone: 'UTC',
  })
  return t.lastSet(formatDate(reportedAt.slice(0, 10), t), time)
}

/** US-13: the admin updates availability for the mechanic when they ask (Figma H2). */
export function AvailabilityCard({ availability, busy, onUpdate }: Props) {
  const t = useT()
  const [choice, setChoice] = useState<Reported | null>(availability.reported_status)
  const changed = choice !== null && choice !== availability.reported_status

  return (
    <section className="side-card" aria-labelledby="availability-title">
      <h2 id="availability-title">{t.availabilityTitle}</h2>
      <p className="muted small">{t.availabilityHelp}</p>
      <div className="option-list" role="radiogroup" aria-label={t.availabilityTitle}>
        {OPTIONS.map((o) => (
          <label key={o} className={choice === o ? 'selected' : undefined}>
            <input
              type="radio"
              name="availability"
              value={o}
              checked={choice === o}
              onChange={() => setChoice(o)}
            />
            {t.availabilityWords[o]}
          </label>
        ))}
      </div>
      <button type="button" className="secondary" disabled={!changed || busy} onClick={() => choice && onUpdate(choice)}>
        {busy ? t.updating : t.updateAvailability}
      </button>
      <p className="muted small">{lastSet(availability.reported_at, t)}</p>
    </section>
  )
}
