import { getUsage } from '../../api/admin'
import type { Count, Usage } from '../../domain/types'
import { BarChart, type Bar } from '../common/BarChart'
import { StatTile } from '../common/StatTile'
import { Illustration } from '../common/Illustration'
import { ICON } from '../common/icons'
import { isOwner } from '../../domain/roles'
import { useAuth } from '../auth/authContext'
import { Loading } from '../common/Loading'
import { useApi } from '../common/useApi'

const STATUS_LABEL: Record<string, string> = {
  assessed: 'Assessed',
  pending: 'Pending',
  self_reported: 'Self-reported',
  suspended: 'Suspended',
  accepted: 'Accepted',
  declined: 'Declined',
  open: 'Open',
  dismissed: 'Dismissed',
  upheld: 'Upheld',
}

const bars = (counts: Count[]): Bar[] =>
  counts.map((c) => ({ label: STATUS_LABEL[c.label] ?? c.label, value: c.count }))

/** "14 Dec" from "2026-12-14". */
const shortDate = (iso: string) =>
  new Date(`${iso}T00:00:00Z`).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', timeZone: 'UTC' })

/** #226: how AutoCare is used, from counts only. No tracking, no third-party analytics. */
export function UsagePage() {
  const { state, reload } = useApi<Usage>(getUsage, 'usage', 'Could not load usage.')
  return (
    <>
      <div className="hero">
        <div>
          <h1>Usage</h1>
          <p className="muted page-intro">Totals from AutoCare's own records. Nothing extra is tracked about anyone.</p>
        </div>
        <Illustration name="analytics" className="hero-art" />
      </div>
      {state.kind === 'loading' && <Loading label="Loading usage…" />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {state.message}{' '}
          <button type="button" className="link" onClick={reload}>
            Try again
          </button>
        </div>
      )}
      {state.kind === 'ready' && <UsageView u={state.data} />}
    </>
  )
}

function UsageView({ u }: { u: Usage }) {
  const { session } = useAuth()
  const owner = isOwner(session?.user)
  const min = u.min_count
  return (
    <>
      <div className="privacy-note">
        <strong>Privacy:</strong> counts about drivers from 1 to {min - 1} show as "fewer than {min}", so no one can be
        picked out. For the same reason, weekly and per-model driver numbers don't open a list of names.
      </div>

      <dl className="stat-tiles">
        <StatTile
          tone="teal"
          icon={ICON.driver}
          label="Drivers"
          value={u.drivers}
          min={min}
          to={owner ? '/users?role=driver' : undefined}
          linkLabel="See drivers"
        />
        <StatTile tone="amber" icon={ICON.car} label="Cars registered" value={u.vehicles} min={min} />
        <StatTile tone="green" icon={ICON.wrench} label="Services logged" value={u.services_logged} min={min} />
        <StatTile
          tone="rust"
          icon={ICON.garage}
          label="Mechanic listings"
          value={u.listings}
          min={min}
          to="/listings"
          linkLabel="See listings"
        />
      </dl>

      <div className="chart-grid">
        <BarChart
          title="New drivers per week"
          icon={ICON.driver}
          min={min}
          bars={u.weekly.map((w) => ({ label: `w/c ${shortDate(w.week_start)}`, value: w.sign_ups }))}
        />
        <BarChart
          title="Services logged per week"
          icon={ICON.wrench}
          min={min}
          bars={u.weekly.map((w) => ({ label: `w/c ${shortDate(w.week_start)}`, value: w.services_logged }))}
        />
        <BarChart
          title="Cars by model"
          icon={ICON.car}
          min={min}
          bars={u.vehicles_by_model.length ? bars(u.vehicles_by_model) : [{ label: 'No cars yet', value: 0 }]}
        />
        <BarChart
          title="Listings by assessment"
          icon={ICON.garage}
          bars={bars(u.listings_by_status).map((b, i) => ({
            ...b,
            to: `/listings?status=${u.listings_by_status[i].label}`,
          }))}
        />
        <BarChart title="Job requests"
          icon={ICON.bell} bars={bars(u.job_requests_by_status)} />
        <BarChart
          title="Complaints"
          icon={ICON.alert}
          bars={bars(u.complaints_by_status).map((b) => ({ ...b, to: '/complaints' }))}
        />
      </div>
    </>
  )
}
