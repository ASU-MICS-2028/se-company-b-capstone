import { useEffect, useRef } from 'react'
import { Link } from 'react-router'
import { serviceName, servicesOf } from '../../domain/assessment'
import { availabilityLabel, displayName, formatDate, listingState } from '../../domain/mechanics'
import type { AdminMechanic } from '../../domain/types'
import { ToolIcon } from '../common/ToolIcon'
import { AssessmentChip, DemoTag, ListingChip } from './StatusChips'
import { useT } from '../../i18n/i18nContext'

/**
 * A quick look at one listing without leaving the table. Keeps the table rows short; the
 * full page (assess, suspend, history) is one click away. Escape, the backdrop or Close
 * shuts it, and focus starts on Close.
 */
export function QuickView({ m, onClose }: { m: AdminMechanic; onClose: () => void }) {
  const t = useT()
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
              {t.quickPlace(m.id, m.neighbourhood, String(m.service_radius_km))}
            </p>
          </div>
          <button type="button" className="icon-button" ref={closeRef} onClick={onClose} aria-label={t.close}>
            ×
          </button>
        </header>

        <div className="quick-chips">
          <AssessmentChip status={m.assessment_status} />
          <ListingChip state={listingState(m)} />
        </div>

        {m.suspension_reason && (
          <p className="quick-warn">
            <strong>{t.quickSuspended}</strong> {m.suspension_reason}
          </p>
        )}

        <dl className="quick-facts">
          <div>
            <dt>{t.colAvailability}</dt>
            <dd>
              <span className={`avail-dot avail-${m.availability.status}`} aria-hidden="true" />
              {availabilityLabel(m.availability, new Date(), t)}
            </dd>
          </div>
          <div>
            <dt>{t.lastAssessed}</dt>
            <dd>
              {formatDate(m.assessed_on, t)}
              {m.assessor && <span className="muted small block">{t.assessedBy(m.assessor)}</span>}
            </dd>
          </div>
        </dl>

        <h3 className="quick-sub">
          {t.servicesTitle} <span className="muted small">· {t.servicesAssessedOf(assessed, services.length)}</span>
        </h3>
        {services.length === 0 ? (
          <p className="muted small">{t.noServices}</p>
        ) : (
          <ul className="quick-services">
            {services.map((s) => (
              <li key={s.category}>
                <span>{serviceName(t, s.category, s.label)}</span>
                <span className={`chip chip-${s.verification}`}>{t.verificationLabels[s.verification]}</span>
              </li>
            ))}
          </ul>
        )}

        <div className="actions">
          <Link to={`/mechanics/${id}`} className="button-link">
            <ToolIcon name="wrench" />
            {t.openListing}
          </Link>
          <Link to={`/mechanics/${id}/complaints`} className="cancel-link">
            {t.viewComplaints}
          </Link>
        </div>
      </div>
    </div>
  )
}
