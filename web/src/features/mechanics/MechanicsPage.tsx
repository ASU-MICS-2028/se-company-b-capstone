import { useState } from 'react'
import { Link, useLocation } from 'react-router'
import { availabilityLabel, displayName, formatDate, listingState } from '../../domain/mechanics'
import type { AssessmentStatus } from '../../domain/types'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
import { AssessmentChip, DemoTag, ListingChip } from './StatusChips'
import { useToast } from '../common/useToast'
import { useMechanics } from './useMechanics'
import { useStatusCounts } from './useStatusCounts'

const PAGE_SIZE = 20
// Short chip words from Figma H1 (t.filterLabels); the table chips keep the full labels.
const FILTERS: (AssessmentStatus | undefined)[] = [undefined, 'assessed', 'pending', 'self_reported', 'suspended']

/** US-12: every listing, with demo records labelled (D-007). */
export function MechanicsPage() {
  const t = useT()
  const [page, setPage] = useState(1)
  const [status, setStatus] = useState<AssessmentStatus | undefined>(undefined)
  const [attempt, setAttempt] = useState(0)
  const { state, retry } = useMechanics(page, PAGE_SIZE, status)
  const counts = useStatusCounts(attempt)
  const location = useLocation()
  // A toast handed over by another page, e.g. "Listing created…" after Add a mechanic (H6s).
  const { toast } = useToast((location.state as { toast?: string } | null)?.toast ?? null)

  const total = state.kind === 'ready' ? state.page.total : 0
  const pageCount = Math.max(1, Math.ceil(total / PAGE_SIZE))

  return (
    <>
      <div className="page-head">
        <div>
          <h1>{t.listingsTitle}</h1>
          {state.kind === 'ready' && (
            <p className="muted">{t.listingCount(total)}</p>
          )}
        </div>
        <Link to="/mechanics/new" className="button-link">
          Add a mechanic
        </Link>
      </div>

      <div className="filter-chips" role="group" aria-label={t.filterAria}>
        {FILTERS.map((f) => (
          <button
            key={f ?? 'all'}
            type="button"
            className="filter-chip"
            aria-pressed={status === f}
            onClick={() => {
              setStatus(f)
              setPage(1)
            }}
          >
            {t.filterLabels[f ?? 'all']}
            {counts && ` (${counts[f ?? 'all']})`}
          </button>
        ))}
      </div>

      {state.kind === 'loading' && <p role="status">{t.loadingListings}</p>}

      {state.kind === 'error' && (
        <div role="alert" className="error">
          {errorText(t, state.error, t.loadListingsError)}{' '}
          <button
            type="button"
            className="link"
            onClick={() => {
              retry()
              setAttempt((n) => n + 1)
            }}
          >
            {t.tryAgain}
          </button>
        </div>
      )}

      {state.kind === 'ready' && state.page.items.length === 0 && (
        <p className="empty">{t.noMatch}</p>
      )}

      {state.kind === 'ready' && state.page.items.length > 0 && (
        <div className="table-wrap">
          <table>
            <caption className="visually-hidden">{t.listingsTitle}</caption>
            <thead>
              <tr>
                <th scope="col">{t.colGarage}</th>
                <th scope="col">{t.colArea}</th>
                <th scope="col">{t.colAssessment}</th>
                <th scope="col">{t.colAssessedOn}</th>
                <th scope="col">{t.colAvailability}</th>
                <th scope="col">{t.colInSearch}</th>
                <th scope="col">
                  <span className="visually-hidden">{t.colOpen}</span>
                </th>
              </tr>
            </thead>
            <tbody>
              {/* .map() turns each item into a row, like ListView.builder */}
              {state.page.items.map((m) => (
                <tr key={m.id}>
                  <th scope="row">
                    <Link className="row-link" to={`/mechanics/${encodeURIComponent(m.id)}`}>
                      {displayName(m)}
                    </Link>{' '}
                    {m.is_demo && <DemoTag />}
                    <div className="muted small">{m.id}</div>
                  </th>
                  <td>{m.neighbourhood}</td>
                  <td>
                    <AssessmentChip status={m.assessment_status} />
                  </td>
                  <td>
                    {formatDate(m.assessed_on, t)}
                    {m.assessor && <div className="muted small">{m.assessor}</div>}
                  </td>
                  <td>{availabilityLabel(m.availability, new Date(), t)}</td>
                  <td>
                    <ListingChip state={listingState(m)} />
                  </td>
                  <td className="chevron" aria-hidden="true">
                    ›
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          <p className="muted small table-note">{t.suspendedNote}</p>
        </div>
      )}

      {state.kind === 'ready' && pageCount > 1 && (
        <nav className="pager" aria-label={t.pagerAria}>
          <button type="button" disabled={page <= 1} onClick={() => setPage(page - 1)}>
            {t.previous}
          </button>
          <span>{t.pageOf(page, pageCount)}</span>
          <button type="button" disabled={page >= pageCount} onClick={() => setPage(page + 1)}>
            {t.next}
          </button>
        </nav>
      )}
      {toast}
    </>
  )
}
