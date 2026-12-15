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

const countOf = (list: { label: string; count: number | null }[], label: string) =>
  list.find((c) => c.label === label)?.count ?? 0

function greeting(now = new Date()): string {
  const h = now.getHours()
  return h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening'
}

/** #226: the console's home page. What's happening today, and what needs someone's attention. */
export function OverviewPage() {
  const { session } = useAuth()
  const usage = useApi<Usage>(getUsage, 'usage', 'Could not load the overview.')
  const waiting = useApi<Page<AdminMechanic>>(
    (t) => listMechanics(t, { page: 1, pageSize: 5, status: 'pending' }),
    'pending',
    'Could not load listings waiting for an assessment.',
  )
  const first = session?.user.full_name.split(' ')[0]

  return (
    <>
      <div className="hero">
        <div>
          <h1>
            {greeting()}
            {first ? `, ${first}` : ''}
          </h1>
          <p className="muted page-intro">Here's how AutoCare looks right now.</p>
        </div>
        <Illustration name="car-repair" className="hero-art" />
      </div>

      {usage.state.kind === 'loading' && <Loading label="Loading the overview…" />}
      {usage.state.kind === 'error' && (
        <div role="alert" className="error">
          {usage.state.message}{' '}
          <button type="button" className="link" onClick={usage.reload}>
            Try again
          </button>
        </div>
      )}
      {usage.state.kind === 'ready' && <Gauges u={usage.state.data} />}

      <div className="overview-grid">
        <section className="side-card" aria-labelledby="attention-title">
          <h2 id="attention-title">Needs attention</h2>
          <p className="muted small">New listings waiting for their first assessment.</p>
          {waiting.state.kind === 'loading' && <Loading label="Loading listings…" />}
          {waiting.state.kind === 'error' && (
            <p role="alert" className="error">
              {waiting.state.message}
            </p>
          )}
          {waiting.state.kind === 'ready' && waiting.state.data.items.length === 0 && (
            <EmptyState title="Nothing waiting">Every listing has been looked at.</EmptyState>
          )}
          {waiting.state.kind === 'ready' && waiting.state.data.items.length > 0 && (
            <ul className="attention-list">
              {waiting.state.data.items.map((m) => (
                <li key={m.id}>
                  <Link to={`/mechanics/${encodeURIComponent(m.id)}`}>{displayName(m)}</Link>
                  <span className="muted small">
                    {m.neighbourhood}
                    {m.is_demo && ' · DEMO'}
                  </span>
                </li>
              ))}
            </ul>
          )}
          {waiting.state.kind === 'ready' && waiting.state.data.total > waiting.state.data.items.length && (
            <Link to="/listings" className="small">
              See all {waiting.state.data.total} waiting
            </Link>
          )}
        </section>

        {usage.state.kind === 'ready' && (
          <section className="side-card" aria-labelledby="drivers-title">
            <h2 id="drivers-title">Drivers this week</h2>
            <dl className="stat-list">
              <div>
                <dt>New sign-ups</dt>
                <dd>{showCount(usage.state.data.new_drivers_7d, usage.state.data.min_count)}</dd>
              </div>
              <div>
                <dt>Services logged</dt>
                <dd>{showCount(usage.state.data.services_logged_7d, usage.state.data.min_count)}</dd>
              </div>
              <div>
                <dt>All drivers</dt>
                <dd>{showCount(usage.state.data.drivers, usage.state.data.min_count)}</dd>
              </div>
            </dl>
            <p className="muted small">
              Updated {formatDate(usage.state.data.generated_at.slice(0, 10))}. <Link to="/usage">See usage</Link>
            </p>
          </section>
        )}
      </div>
    </>
  )
}

function Gauges({ u }: { u: Usage }) {
  const assessed = countOf(u.listings_by_status, 'assessed')
  const open = countOf(u.complaints_by_status, 'open')
  const pendingJobs = countOf(u.job_requests_by_status, 'pending')
  return (
    <div className="gauges">
      <Gauge
        label="Listings assessed"
        value={assessed}
        total={u.listings}
        caption="Checked by Nkenten"
        to="/listings?status=assessed"
      />
      <Gauge
        label="Available now"
        value={u.available_now}
        total={u.published}
        caption="Of the listings drivers can find"
      />
      <Gauge
        label="Open complaints"
        value={open}
        caption={open === 0 ? 'Nice and quiet' : 'Waiting for a decision'}
        tone={open === 0 ? 'ok' : 'alert'}
        to="/complaints"
      />
      <Gauge
        label="Job requests waiting"
        value={pendingJobs}
        caption="Not answered by a mechanic yet"
        tone={pendingJobs === 0 ? 'ok' : 'warn'}
      />
    </div>
  )
}
