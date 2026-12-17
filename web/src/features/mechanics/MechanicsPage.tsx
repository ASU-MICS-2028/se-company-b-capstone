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
import { Pager } from '../common/Pager'
import { SearchBox } from '../common/SearchBox'
import { QuickView } from './QuickView'
import { useMechanics } from './useMechanics'
import { useStatusCounts } from './useStatusCounts'
import { ToolIcon } from '../common/ToolIcon'
import { Avatar } from '../common/Avatar'

const PAGE_SIZE = 10
// Short chip words from Figma H1 (t.filterLabels); the table chips keep the full labels.
const FILTERS: (AssessmentStatus | undefined)[] = [undefined, 'assessed', 'pending', 'self_reported', 'suspended']

/** US-12: every listing, with demo records labelled (D-007). */
export function MechanicsPage() {
  const t = useT()
  const [params, setParams] = useSearchParams()
  const status = FILTERS.find((f) => f !== undefined && f === params.get('status'))
  const q = params.get('q') ?? ''
  // Filter and search live in the address, so a link can open them (e.g. from Usage).
  const setQuery = (next: { status?: AssessmentStatus; q?: string }) => {
    const out: Record<string, string> = {}
    if (next.status) out.status = next.status
    if (next.q) out.q = next.q
    setParams(out, { replace: true })
  }
  const setStatus = (s: AssessmentStatus | undefined) => setQuery({ status: s, q })
  const onSearch = (text: string) => setQuery({ status, q: text })
  // The page number belongs to one filter and search: a new one starts again at page 1.
  const key = `${status ?? ''}|${q}`
  const [paging, setPaging] = useState<{ key: string; page: number }>({ key, page: 1 })
  const page = paging.key === key ? paging.page : 1
  const setPage = (p: number) => setPaging({ key, page: p })
  const [attempt, setAttempt] = useState(0)
  const { state, retry } = useMechanics(page, PAGE_SIZE, status, q)
  const counts = useStatusCounts(attempt)
  const location = useLocation()
  const { session } = useAuth()
  const [preview, setPreview] = useState<AdminMechanic | null>(null)
  const closePreview = useCallback(() => setPreview(null), [setPreview])
  // A toast handed over by another page, e.g. "Listing created…" after Add a mechanic (H6s).
  const { toast } = useToast((location.state as { toast?: string } | null)?.toast ?? null)

  const total = state.kind === 'ready' ? state.page.total : 0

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

      <SearchBox
        id="listing-search"
        label={t.searchListings}
        placeholder={t.searchListingsPlaceholder}
        value={q}
        onSearch={onSearch}
      />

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
        <EmptyState title={q ? t.noSearchMatch(q) : t.noMatch}>{t.tryAnotherFilter}</EmptyState>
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
                      <Avatar name={displayName(m)} id={m.id} />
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

      {state.kind === 'ready' && total > 0 && (
        <Pager page={page} pageSize={PAGE_SIZE} total={total} onPage={setPage} />
      )}
      {preview && <QuickView m={preview} onClose={closePreview} />}
      {toast}
    </>
  )
}

/** "4 services, 2 assessed": the details are in the quick view. */
function ServicesCount({ m }: { m: AdminMechanic }) {
  const t = useT()
  const all = servicesOf(m)
  return <>{t.servicesCount(all.length, all.filter((x) => x.verification === 'assessed').length)}</>
}
