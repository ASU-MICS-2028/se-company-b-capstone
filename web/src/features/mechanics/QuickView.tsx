import { useEffect, useRef } from 'react'
import { Link } from 'react-router'
import { servicesOf } from '../../domain/assessment'
import { availabilityLabel, displayName, formatDate, listingState } from '../../domain/mechanics'
import type { AdminMechanic } from '../../domain/types'
import { ToolIcon } from '../common/ToolIcon'
import { AssessmentChip, DemoTag, ListingChip } from './StatusChips'

const VERIFICATION = { assessed: 'Assessed', self_reported: 'Self-reported', pending: 'Pending' } as const

/**
 * A quick look at one listing without leaving the table. Keeps the table rows short; the
 * full page (assess, suspend, history) is one click away. Escape, the backdrop or Close
 * shuts it, and focus starts on Close.
 */
export function QuickView({ m, onClose }: { m: AdminMechanic; onClose: () => void }) {
  const closeRef = useRef<HTMLButtonElement>(null)
  useEffect(() => {
    closeRef.current?.focus()
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && onClose()
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [onClose])

  const services = servicesOf(m)
  const assessed = services.filter((s) => s.verification === 'assessed').length
  const id = encodeURIComponent(m.id)

  return (
    <div className="overlay" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div role="dialog" aria-modal="true" aria-labelledby="quick-title" className="dialog quick-view">
        <header className="quick-head">
          <div>
            <h2 id="quick-title">
              {displayName(m)} {m.is_demo && <DemoTag />}
            </h2>
            <p className="muted small">
              {m.id} · {m.neighbourhood} · works within {m.service_radius_km} km
            </p>
          </div>
          <button type="button" className="icon-button" ref={closeRef} onClick={onClose} aria-label="Close">
            ×
          </button>
        </header>

        <div className="quick-chips">
          <AssessmentChip status={m.assessment_status} />
          <ListingChip state={listingState(m)} />
        </div>

        {m.suspension_reason && (
          <p className="quick-warn">
            <strong>Suspended:</strong> {m.suspension_reason}
          </p>
        )}

        <dl className="quick-facts">
          <div>
            <dt>Availability</dt>
            <dd>
              <span className={`avail-dot avail-${m.availability.status}`} aria-hidden="true" />
              {availabilityLabel(m.availability)}
            </dd>
          </div>
          <div>
            <dt>Last assessed</dt>
            <dd>
              {formatDate(m.assessed_on)}
              {m.assessor && <span className="muted small block">by {m.assessor}</span>}
            </dd>
          </div>
        </dl>

        <h3 className="quick-sub">
          Services <span className="muted small">· {assessed} of {services.length} assessed</span>
        </h3>
        {services.length === 0 ? (
          <p className="muted small">No services yet.</p>
        ) : (
          <ul className="quick-services">
            {services.map((s) => (
              <li key={s.category}>
                <span>{s.label}</span>
                <span className={`chip chip-${s.verification}`}>{VERIFICATION[s.verification]}</span>
              </li>
            ))}
          </ul>
        )}

        <div className="actions">
          <Link to={`/mechanics/${id}`} className="button-link">
            <ToolIcon name="wrench" />
            Open listing
          </Link>
          <Link to={`/mechanics/${id}/complaints`} className="cancel-link">
            View complaints
          </Link>
        </div>
      </div>
    </div>
  )
}
