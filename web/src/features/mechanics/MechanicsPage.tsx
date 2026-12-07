import { useState } from 'react'
import { Link, useLocation } from 'react-router'
import { availabilityLabel, displayName, formatDate, listingState } from '../../domain/mechanics'
import type { AssessmentStatus } from '../../domain/types'
import { AssessmentChip, DemoTag, ListingChip } from './StatusChips'
import { useToast } from '../common/useToast'
import { useMechanics } from './useMechanics'
import { useStatusCounts } from './useStatusCounts'

const PAGE_SIZE = 20
// Short chip words from Figma H1; the table chips keep the full labels.
const FILTERS: { status: AssessmentStatus | undefined; label: string }[] = [
  { status: undefined, label: 'All' },
  { status: 'assessed', label: 'Assessed' },
  { status: 'pending', label: 'Pending' },
  { status: 'self_reported', label: 'Self-reported' },
  { status: 'suspended', label: 'Suspended' },
]

/** US-12: every listing, with demo records labelled (D-007). */
export function MechanicsPage() {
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
          <h1>Mechanic listings</h1>
          {state.kind === 'ready' && (
            <p className="muted">
              {total} {total === 1 ? 'listing' : 'listings'}
            </p>
          )}
        </div>
        <Link to="/mechanics/new" className="button-link">
          Add a mechanic
        </Link>
      </div>

      <div className="filter-chips" role="group" aria-label="Filter by assessment">
        {FILTERS.map((f) => (
          <button
            key={f.label}
            type="button"
            className="filter-chip"
            aria-pressed={status === f.status}
            onClick={() => {
              setStatus(f.status)
              setPage(1)
            }}
          >
            {f.label}
            {counts && ` (${counts[f.status ?? 'all']})`}
          </button>
        ))}
      </div>

      {state.kind === 'loading' && <p role="status">Loading listings…</p>}

      {state.kind === 'error' && (
        <div role="alert" className="error">
          {state.message}{' '}
          <button
            type="button"
            className="link"
            onClick={() => {
              retry()
              setAttempt((n) => n + 1)
            }}
          >
            Try again
          </button>
        </div>
      )}

      {state.kind === 'ready' && state.page.items.length === 0 && (
        <p className="empty">No listings match this filter.</p>
      )}

      {state.kind === 'ready' && state.page.items.length > 0 && (
        <div className="table-wrap">
          <table>
            <caption className="visually-hidden">Mechanic listings</caption>
            <thead>
              <tr>
                <th scope="col">Garage</th>
                <th scope="col">Area</th>
                <th scope="col">Assessment</th>
                <th scope="col">Assessed on</th>
                <th scope="col">Availability</th>
                <th scope="col">In search</th>
                <th scope="col">
                  <span className="visually-hidden">Open</span>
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
                    {formatDate(m.assessed_on)}
                    {m.assessor && <div className="muted small">{m.assessor}</div>}
                  </td>
                  <td>{availabilityLabel(m.availability)}</td>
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
          <p className="muted small table-note">Suspended listings never appear to drivers.</p>
        </div>
      )}

      {state.kind === 'ready' && pageCount > 1 && (
        <nav className="pager" aria-label="Pages">
          <button type="button" disabled={page <= 1} onClick={() => setPage(page - 1)}>
            Previous
          </button>
          <span>
            Page {page} of {pageCount}
          </span>
          <button type="button" disabled={page >= pageCount} onClick={() => setPage(page + 1)}>
            Next
          </button>
        </nav>
      )}
      {toast}
    </>
  )
}
