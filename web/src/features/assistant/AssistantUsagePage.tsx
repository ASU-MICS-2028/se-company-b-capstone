import { useEffect, useState } from 'react'
import { getAssistantUsage } from '../../api/admin'
import { formatDate } from '../../domain/mechanics'
import type { AssistantUsage } from '../../domain/types'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
import { useAuth } from '../auth/authContext'
import { BarChart } from '../common/BarChart'
import { Gauge } from '../common/Gauge'
import { ICON } from '../common/icons'
import { Illustration } from '../common/Illustration'
import { EmptyState, Loading } from '../common/Loading'
import { StatTile } from '../common/StatTile'

const RANGES = [7, 30]

type State = { kind: 'loading' } | { kind: 'error'; error: unknown } | { kind: 'ready'; usage: AssistantUsage }

/** What kind of messages the AutoCare assistant gets: anonymous counts only (NFR-06). */
export function AssistantUsagePage() {
  const { session } = useAuth()
  const token = session?.token
  const t = useT()
  const [days, setDays] = useState(7)
  const [attempt, setAttempt] = useState(0)
  const key = `${days}|${attempt}`
  const [result, setResult] = useState<{ key: string; state: State } | null>(null)

  useEffect(() => {
    if (!token) return
    let cancelled = false
    getAssistantUsage(token, days).then(
      (usage) => !cancelled && setResult({ key, state: { kind: 'ready', usage } }),
      (error: unknown) => !cancelled && setResult({ key, state: { kind: 'error', error } }),
    )
    return () => {
      cancelled = true
    }
  }, [token, days, key])

  const state: State = result?.key === key ? result.state : { kind: 'loading' }

  return (
    <>
      <div className="hero">
        <div>
          <h1>{t.assistantUsageTitle}</h1>
          <p className="muted page-intro">{t.assistantUsageIntro}</p>
        </div>
        <Illustration name="analytics" className="hero-art" />
      </div>

      <div className="period-bar" role="group" aria-label={t.usageRangeAria}>
        <span className="muted small">{t.periodLabel}</span>
        <div className="segmented">
          {RANGES.map((n) => (
            <button
              key={n}
              type="button"
              aria-label={t.usageLastDays(n)}
              aria-pressed={days === n}
              onClick={() => setDays(n)}
            >
              {t.daysShort(n)}
            </button>
          ))}
        </div>
      </div>

      {state.kind === 'loading' && <Loading label={t.usageLoading} />}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {errorText(t, state.error, t.usageLoadError)}{' '}
          <button type="button" className="link" onClick={() => setAttempt((n) => n + 1)}>
            {t.tryAgain}
          </button>
        </div>
      )}
      {state.kind === 'ready' && <UsageView usage={state.usage} />}
    </>
  )
}

function UsageView({ usage }: { usage: AssistantUsage }) {
  const t = useT()
  const { totals } = usage
  const asked = totals.messages + totals.errors + totals.limited
  const shortDate = (iso: string) =>
    new Date(`${iso}T00:00:00Z`).toLocaleDateString(t.locale, { day: 'numeric', month: 'short', timeZone: 'UTC' })
  const bars = (counts: Record<string, number>, labels: Record<string, string>) =>
    Object.entries(counts).map(([k, n]) => ({ label: labels[k] ?? k, value: n }))

  if (asked === 0) {
    return (
      <>
        <p className="period-summary small">{t.assistantSince(formatDate(usage.since, t))}</p>
        <EmptyState title={t.assistantEmpty}>{t.assistantEmptyBody}</EmptyState>
      </>
    )
  }

  const latency =
    totals.avg_latency_ms === null ? t.none : t.usageSeconds((totals.avg_latency_ms / 1000).toFixed(1))
  const stop = usage.by_urgency.stop ?? 0

  return (
    <>
      <p className="period-summary small">{t.assistantSince(formatDate(usage.since, t))}</p>

      <div className="assistant-top">
        <Gauge
          label={t.assistantAnsweredShare}
          value={totals.messages}
          total={asked}
          caption={t.assistantProblems(totals.errors, totals.limited)}
          tone={totals.errors + totals.limited === 0 ? 'ok' : 'warn'}
        />
        <dl className="stat-tiles">
          <StatTile tone="teal" icon={ICON.chat} label={t.usageAnswered} value={totals.messages} />
          <StatTile tone="green" icon={ICON.garage} label={t.usageSearched} value={totals.searched_mechanics} />
          <StatTile tone="amber" icon={ICON.pin} label={t.usageNeedsLocation} value={totals.needs_location} />
          <div className="stat-tile tone-rust">
            <span className="tile-icon" aria-hidden="true">
              <svg viewBox="0 0 24 24">
                <path d={ICON.clock} />
              </svg>
            </span>
            <dt>{t.usageLatency}</dt>
            <dd>{latency}</dd>
          </div>
        </dl>
      </div>

      {stop > 0 && (
        <p className="quick-warn assistant-stop" role="note">
          {t.assistantStopNote(stop)}
        </p>
      )}

      <div className="chart-grid">
        <BarChart
          title={t.assistantPerDay}
          icon={ICON.chat}
          bars={usage.by_day.map((d) => ({ label: shortDate(d.date), value: d.messages }))}
        />
        <BarChart title={t.usageByTopic} icon={ICON.wrench} bars={bars(usage.by_topic, t.usageTopics)} />
        <BarChart title={t.usageByUrgency} icon={ICON.alert} bars={bars(usage.by_urgency, t.usageUrgencies)} />
        <BarChart title={t.usageByInput} icon={ICON.car} bars={bars(usage.by_input, t.usageInputs)} />
      </div>

      <details className="as-table assistant-days">
        <summary>{t.assistantDayTable}</summary>
        <div className="table-wrap">
          <table>
            <caption className="visually-hidden">{t.usageByDay}</caption>
            <thead>
              <tr>
                <th scope="col">{t.usageDay}</th>
                <th scope="col">{t.usageAnswered}</th>
                <th scope="col">{t.usageErrors}</th>
                <th scope="col">{t.usageLimited}</th>
              </tr>
            </thead>
            <tbody>
              {[...usage.by_day].reverse().map((d) => (
                <tr key={d.date}>
                  <th scope="row">{shortDate(d.date)}</th>
                  <td data-label={t.usageAnswered}>{d.messages}</td>
                  <td data-label={t.usageErrors}>{d.errors}</td>
                  <td data-label={t.usageLimited}>{d.limited}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </details>
    </>
  )
}
