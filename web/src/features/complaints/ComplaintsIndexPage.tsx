import { Link } from 'react-router'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
import { displayName } from '../../domain/mechanics'
import { AssessmentChip, DemoTag } from '../mechanics/StatusChips'
import { useMechanics } from '../mechanics/useMechanics'
import { Loading } from '../common/Loading'

/** Complaints are kept per listing (contract), so this page picks the listing first. */
export function ComplaintsIndexPage() {
  const { state, retry } = useMechanics(1, 100, undefined)
  const t = useT()

  return (
    <>
      <h1>Complaints</h1>
      <p className="muted">Complaints are kept per listing. Choose the listing the driver complained about.</p>

      {state.kind === 'loading' && <Loading label="Loading listings…" />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {errorText(t, state.error, t.loadListingsError)}{' '}
          <button type="button" className="link" onClick={retry}>
            Try again
          </button>
        </div>
      )}
      {state.kind === 'ready' && (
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
                  <td>{m.neighbourhood}</td>
                  <td>
                    <AssessmentChip status={m.assessment_status} />
                  </td>
                  <td className="chevron" aria-hidden="true">
                    ›
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </>
  )
}
