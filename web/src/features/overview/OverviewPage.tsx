import { Link } from 'react-router'
import { getUsage, listMechanics } from '../../api/admin'
import { displayName, formatDate } from '../../domain/mechanics'
import { showCount } from '../../domain/roles'
import type { AdminMechanic, Page, Usage } from '../../domain/types'
import { useAuth } from '../auth/authContext'
import { Gauge } from '../common/Gauge'
import { Illustration } from '../common/Illustration'
import { EmptyState, Loading } from '../common/Loading'
import { useApi } from '../common/useApi'
import { useT } from '../../i18n/i18nContext'
import type { Messages } from '../../i18n/en'

const countOf = (list: { label: string; count: number | null }[], label: string) =>
  list.find((c) => c.label === label)?.count ?? 0

function greeting(t: Messages, now = new Date()): string {
  const h = now.getHours()
  return h < 12 ? t.greetingMorning : h < 17 ? t.greetingAfternoon : t.greetingEvening
}

/** #226: the console's home page. What's happening today, and what needs someone's attention. */
export function OverviewPage() {
  const { session } = useAuth()
  const t = useT()
  const usage = useApi<Usage>(getUsage, 'usage', t.loadOverviewError)
  const waiting = useApi<Page<AdminMechanic>>(
    (t) => listMechanics(t, { page: 1, pageSize: 5, status: 'pending' }),
    'pending',
    t.loadWaitingError,
  )
  const first = session?.user.full_name.split(' ')[0]

  return (
    <>
      <div className="hero">
        <div>
          <h1>
            {greeting(t)}
            {first ? `, ${first}` : ''}
          </h1>
          <p className="muted page-intro">{t.overviewIntro}</p>
        </div>
        <Illustration name="car-repair" className="hero-art" />
      </div>

      {usage.state.kind === 'loading' && <Loading label={t.loadingOverview} />}
      {usage.state.kind === 'error' && (
        <div role="alert" className="error">
          {usage.state.message}{' '}
          <button type="button" className="link" onClick={usage.reload}>
            {t.tryAgain}
          </button>
        </div>
      )}
      {usage.state.kind === 'ready' && <Gauges u={usage.state.data} />}

      <div className="overview-grid">
        <section className="side-card" aria-labelledby="attention-title">
          <h2 id="attention-title">{t.needsAttention}</h2>
          <p className="muted small">{t.needsAttentionHelp}</p>
          {waiting.state.kind === 'loading' && <Loading label={t.loadingListings} />}
          {waiting.state.kind === 'error' && (
            <p role="alert" className="error">
              {waiting.state.message}
            </p>
          )}
          {waiting.state.kind === 'ready' && waiting.state.data.items.length === 0 && (
            <EmptyState title={t.nothingWaiting}>{t.nothingWaitingBody}</EmptyState>
          )}
          {waiting.state.kind === 'ready' && waiting.state.data.items.length > 0 && (
            <ul className="attention-list">
              {waiting.state.data.items.map((m) => (
                <li key={m.id}>
                  <Link to={`/mechanics/${encodeURIComponent(m.id)}`}>{displayName(m)}</Link>
                  <span className="muted small">
                    {m.neighbourhood}
                    {m.is_demo && ` · ${t.demoTag}`}
                  </span>
                </li>
              ))}
            </ul>
          )}
          {waiting.state.kind === 'ready' && waiting.state.data.total > waiting.state.data.items.length && (
            <Link to="/listings" className="small">
              {t.seeAllWaiting(waiting.state.data.total)}
            </Link>
          )}
        </section>

        {usage.state.kind === 'ready' && (
          <section className="side-card" aria-labelledby="drivers-title">
            <h2 id="drivers-title">{t.driversThisWeek}</h2>
            <dl className="stat-list">
              <div>
                <dt>{t.newSignUps}</dt>
                <dd>{showCount(usage.state.data.new_drivers_7d, t, usage.state.data.min_count)}</dd>
              </div>
              <div>
                <dt>{t.servicesLogged}</dt>
                <dd>{showCount(usage.state.data.services_logged_7d, t, usage.state.data.min_count)}</dd>
              </div>
              <div>
                <dt>{t.allDrivers}</dt>
                <dd>{showCount(usage.state.data.drivers, t, usage.state.data.min_count)}</dd>
              </div>
            </dl>
            <p className="muted small">
              {t.updatedOn(formatDate(usage.state.data.generated_at.slice(0, 10), t))} <Link to="/usage">{t.seeUsage}</Link>
            </p>
          </section>
        )}
      </div>
    </>
  )
}

function Gauges({ u }: { u: Usage }) {
  const t = useT()
  const assessed = countOf(u.listings_by_status, 'assessed')
  const open = countOf(u.complaints_by_status, 'open')
  const pendingJobs = countOf(u.job_requests_by_status, 'pending')
  return (
    <div className="gauges">
      <Gauge
        label={t.gaugeAssessed}
        value={assessed}
        total={u.listings}
        caption={t.gaugeAssessedCaption}
        to="/listings?status=assessed"
      />
      <Gauge
        label={t.gaugeAvailable}
        value={u.available_now}
        total={u.published}
        caption={t.gaugeAvailableCaption}
      />
      <Gauge
        label={t.gaugeComplaints}
        value={open}
        caption={open === 0 ? t.gaugeComplaintsQuiet : t.gaugeComplaintsWaiting}
        tone={open === 0 ? 'ok' : 'alert'}
        to="/complaints"
      />
      <Gauge
        label={t.gaugeJobs}
        value={pendingJobs}
        caption={t.gaugeJobsCaption}
        tone={pendingJobs === 0 ? 'ok' : 'warn'}
      />
    </div>
  )
}
