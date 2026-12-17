import { useCallback, useState } from 'react'
import { Link } from 'react-router'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
import { displayName } from '../../domain/mechanics'
import { AssessmentChip, DemoTag } from '../mechanics/StatusChips'
import { useMechanics } from '../mechanics/useMechanics'
import { EmptyState, Loading } from '../common/Loading'
import { Pager } from '../common/Pager'
import { SearchBox } from '../common/SearchBox'
import { ToolIcon } from '../common/ToolIcon'

const PAGE_SIZE = 10

/** Complaints are kept per listing (contract), so this page picks the listing first. */
export function ComplaintsIndexPage() {
  const t = useT()
  const [search, setSearch] = useState({ q: '', page: 1 })
  const onSearch = useCallback((q: string) => setSearch({ q, page: 1 }), [])
  const { state, retry } = useMechanics(search.page, PAGE_SIZE, undefined, search.q)

  return (
    <>
      <h1>Complaints</h1>
      <p className="muted">Complaints are kept per listing. Choose the listing the driver complained about.</p>

      <SearchBox
        id="complaint-search"
        label={t.searchListings}
        placeholder={t.searchListingsPlaceholder}
        value={search.q}
        onSearch={onSearch}
      />

      {state.kind === 'loading' && <Loading label="Loading listings…" />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {errorText(t, state.error, t.loadListingsError)}{' '}
          <button type="button" className="link" onClick={retry}>
            Try again
          </button>
        </div>
      )}
      {state.kind === 'ready' && state.page.items.length === 0 && (
        <EmptyState title={search.q ? t.noSearchMatch(search.q) : t.noMatch} />
      )}
      {state.kind === 'ready' && state.page.items.length > 0 && (
        <div className="table-wrap">
          <table>
            <caption className="visually-hidden">Choose a listing</caption>
            <thead>
              <tr>
                <th scope="col">Garage</th>
                <th scope="col">Area</th>
                <th scope="col">Assessment</th>
                <th scope="col">
                  <span className="visually-hidden">Open</span>
                </th>
              </tr>
            </thead>
            <tbody>
              {state.page.items.map((m) => (
                <tr key={m.id}>
                  <th scope="row">
                    <Link className="row-link" to={`/mechanics/${encodeURIComponent(m.id)}/complaints`}>
                      {displayName(m)}
                    </Link>{' '}
                    {m.is_demo && <DemoTag />}
                  </th>
                  <td data-label={t.colArea}>{m.neighbourhood}</td>
                  <td data-label={t.colAssessment}>
                    <AssessmentChip status={m.assessment_status} />
                  </td>
                  <td className="chevron" aria-hidden="true">
                    <ToolIcon name="right" />
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      {state.kind === 'ready' && state.page.total > 0 && (
        <Pager
          page={search.page}
          pageSize={PAGE_SIZE}
          total={state.page.total}
          onPage={(page) => setSearch((s) => ({ ...s, page }))}
        />
      )}
    </>
  )
}
