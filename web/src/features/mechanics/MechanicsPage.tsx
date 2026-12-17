import { useCallback, useState } from 'react'
import { Link, useLocation, useSearchParams } from 'react-router'
import { servicesOf } from '../../domain/assessment'
import { availabilityLabel, availabilityShort, displayName, listingState } from '../../domain/mechanics'
import type { AdminMechanic, AssessmentStatus } from '../../domain/types'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
import { AssessmentChip, DemoTag, ListingChip } from './StatusChips'
import { canChange } from '../../domain/roles'
import { useAuth } from '../auth/authContext'
import { EmptyState, SkeletonRows } from '../common/Loading'
import { useToast } from '../common/useToast'
import { QuickView } from './QuickView'
import { useMechanics } from './useMechanics'
import { useStatusCounts } from './useStatusCounts'
import { ToolIcon } from '../common/ToolIcon'

const PAGE_SIZE = 20
// Short chip words from Figma H1 (t.filterLabels); the table chips keep the full labels.
const FILTERS: (AssessmentStatus | undefined)[] = [undefined, 'assessed', 'pending', 'self_reported', 'suspended']

/** US-12: every listing, with demo records labelled (D-007). */
export function MechanicsPage() {
  const t = useT()
  const [params, setParams] = useSearchParams()
  const status = FILTERS.find((f) => f !== undefined && f === params.get('status'))
  const setStatus = (s: AssessmentStatus | undefined) => setParams(s ? { status: s } : {}, { replace: true })
  // The page number belongs to one filter: a new filter starts again at page 1.
  const [paging, setPaging] = useState<{ status: AssessmentStatus | undefined; page: number }>({ status, page: 1 })
  const page = paging.status === status ? paging.page : 1
  const setPage = (p: number) => setPaging({ status, page: p })
  const [attempt, setAttempt] = useState(0)
  const { state, retry } = useMechanics(page, PAGE_SIZE, status)
  const counts = useStatusCounts(attempt)
  const location = useLocation()
  const { session } = useAuth()
  const [preview, setPreview] = useState<AdminMechanic | null>(null)
  const closePreview = useCallback(() => setPreview(null), [])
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
        {canChange(session?.user) && (
          <Link to="/mechanics/new" className="button-link cta">
            <span className="cta-plus" aria-hidden="true">
              <svg viewBox="0 0 24 24">
                <path d="M12 5v14M5 12h14" />
              </svg>
            </span>
            {t.addMechanic}
          </Link>
        )}
      </div>

      <div className="filter-chips" role="group" aria-label={t.filterAria}>
        {FILTERS.map((f) => (
          <button
            key={f ?? 'all'}
            type="button"
            className="filter-chip"
            aria-pressed={status === f}
            onClick={() => setStatus(f)}
          >
            {t.filterLabels[f ?? 'all']}
            {counts && ` (${counts[f ?? 'all']})`}
          </button>
        ))}
      </div>

      {state.kind === 'loading' && (
        <>
          <p role="status" className="visually-hidden">
            {t.loadingListings}
          </p>
          <SkeletonRows rows={6} />
        </>
      )}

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
        <EmptyState title={t.noMatch}>{t.tryAnotherFilter}</EmptyState>
      )}

      {state.kind === 'ready' && state.page.items.length > 0 && (
        <div className="table-wrap">
          <table>
            <caption className="visually-hidden">{t.listingsTitle}</caption>
            <thead>
              <tr>
                <th scope="col">{t.colGarage}</th>
                <th scope="col">{t.colAssessment}</th>
                <th scope="col">{t.colAvailability}</th>
                <th scope="col">{t.colInSearch}</th>
                <th scope="col">
                  <span className="visually-hidden">{t.colView}</span>
                </th>
              </tr>
            </thead>
            <tbody>
              {/* .map() turns each item into a row, like ListView.builder */}
              {state.page.items.map((m) => (
                <tr key={m.id}>
                  <th scope="row">
                    <div className="garage-cell">
                      <span className={`avatar tone-${avatarTone(m.id)}`} aria-hidden="true">
                        {initials(displayName(m))}
                      </span>
                      <div className="garage-text">
                        <button
                          type="button"
                          className="row-link"
                          aria-haspopup="dialog"
                          onClick={() => setPreview(m)}
                        >
                          {displayName(m)}
                        </button>
                        {m.is_demo && <DemoTag />}
                        <div className="muted small">
                          {m.neighbourhood} · <ServicesCount m={m} />
                        </div>
                      </div>
                    </div>
                  </th>
                  <td data-label={t.colAssessment}>
                    <AssessmentChip status={m.assessment_status} />
                  </td>
                  <td className="nowrap" data-label={t.colAvailability} title={availabilityLabel(m.availability, new Date(), t)}>
                    <span className={`avail-dot avail-${m.availability.status}`} aria-hidden="true" />
                    {availabilityShort(m.availability, t)}
                  </td>
                  <td data-label={t.colInSearch}>
                    <ListingChip state={listingState(m)} />
                  </td>
                  <td className="chevron" aria-hidden="true">
                    <ToolIcon name="right" />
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
            <ToolIcon name="left" />
            {t.previous}
          </button>
          <span>{t.pageOf(page, pageCount)}</span>
          <button type="button" disabled={page >= pageCount} onClick={() => setPage(page + 1)}>
            {t.next}
            <ToolIcon name="right" />
          </button>
        </nav>
      )}
      {preview && <QuickView m={preview} onClose={closePreview} />}
      {toast}
    </>
  )
}

/** "KA" from "Kojo Auto Works". */
function initials(name: string): string {
  return name
    .split(/\s+/)
    .filter((w) => /^[A-Za-z]/.test(w))
    .slice(0, 2)
    .map((w) => w[0].toUpperCase())
    .join('')
}

/** The same colour for the same listing every time. */
function avatarTone(id: string): string {
  const tones = ['teal', 'amber', 'green', 'rust']
  const n = [...id].reduce((sum, c) => sum + c.charCodeAt(0), 0)
  return tones[n % tones.length]
}

/** "4 services, 2 assessed": the details are in the quick view. */
function ServicesCount({ m }: { m: AdminMechanic }) {
  const t = useT()
  const all = servicesOf(m)
  return <>{t.servicesCount(all.length, all.filter((x) => x.verification === 'assessed').length)}</>
}
