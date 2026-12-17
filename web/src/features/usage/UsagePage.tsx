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
import { useT } from '../../i18n/i18nContext'
import type { Messages } from '../../i18n/en'

const bars = (counts: Count[], labels: Record<string, string>): Bar[] =>
  counts.map((c) => ({ label: labels[c.label] ?? c.label, value: c.count }))

/** "14 Dec" from "2026-12-14". */
const shortDate = (iso: string, t: Messages) =>
  new Date(`${iso}T00:00:00Z`).toLocaleDateString(t.locale, { day: 'numeric', month: 'short', timeZone: 'UTC' })

/** #226: how AutoCare is used, from counts only. No tracking, no third-party analytics. */
export function UsagePage() {
  const t = useT()
  const { state, reload } = useApi<Usage>(getUsage, 'usage', t.loadUsageError)
  return (
    <>
      <div className="hero">
        <div>
          <h1>{t.usageTitle}</h1>
          <p className="muted page-intro">{t.usageIntro}</p>
        </div>
        <Illustration name="analytics" className="hero-art" />
      </div>
      {state.kind === 'loading' && <Loading label={t.loadingUsage} />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {state.message}{' '}
          <button type="button" className="link" onClick={reload}>
            {t.tryAgain}
          </button>
        </div>
      )}
      {state.kind === 'ready' && <UsageView u={state.data} />}
    </>
  )
}

function UsageView({ u }: { u: Usage }) {
  const { session } = useAuth()
  const t = useT()
  const owner = isOwner(session?.user)
  const min = u.min_count
  return (
    <>
      <div className="privacy-note">
        <strong>{t.privacyLabel}</strong> {t.privacyNote(min)}
      </div>

      <dl className="stat-tiles">
        <StatTile
          tone="teal"
          icon={ICON.driver}
          label={t.tileDrivers}
          value={u.drivers}
          min={min}
          to={owner ? '/users?role=driver' : undefined}
          linkLabel={t.seeDrivers}
        />
        <StatTile tone="amber" icon={ICON.car} label={t.tileCars} value={u.vehicles} min={min} />
        <StatTile tone="green" icon={ICON.wrench} label={t.tileServices} value={u.services_logged} min={min} />
        <StatTile
          tone="rust"
          icon={ICON.garage}
          label={t.tileListings}
          value={u.listings}
          min={min}
          to="/listings"
          linkLabel={t.seeListings}
        />
      </dl>

      <div className="chart-grid">
        <BarChart
          title={t.chartSignUps}
          icon={ICON.driver}
          min={min}
          bars={u.weekly.map((w) => ({ label: t.weekOf(shortDate(w.week_start, t)), value: w.sign_ups }))}
        />
        <BarChart
          title={t.chartServices}
          icon={ICON.wrench}
          min={min}
          bars={u.weekly.map((w) => ({ label: t.weekOf(shortDate(w.week_start, t)), value: w.services_logged }))}
        />
        <BarChart
          title={t.chartCars}
          icon={ICON.car}
          min={min}
          bars={
            u.vehicles_by_model.length
              ? bars(u.vehicles_by_model, { 'Other (entered by hand)': t.carsEnteredByHand })
              : [{ label: t.noCarsYet, value: 0 }]
          }
        />
        <BarChart
          title={t.chartListings}
          icon={ICON.garage}
          bars={bars(u.listings_by_status, t.filterLabels).map((b, i) => ({
            ...b,
            to: `/listings?status=${u.listings_by_status[i].label}`,
          }))}
        />
        <BarChart title={t.chartJobs}
          icon={ICON.bell} bars={bars(u.job_requests_by_status, t.jobStatus)} />
        <BarChart
          title={t.chartComplaints}
          icon={ICON.alert}
          bars={bars(u.complaints_by_status, t.complaintStatus).map((b) => ({ ...b, to: '/complaints' }))}
        />
      </div>
    </>
  )
}
