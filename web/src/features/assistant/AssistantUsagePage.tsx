import { useEffect, useState } from 'react'
import { getAssistantUsage } from '../../api/admin'
import type { AssistantUsage } from '../../domain/types'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
import { useAuth } from '../auth/authContext'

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
  const date = (iso: string) =>
    new Date(`${iso}T00:00:00Z`).toLocaleDateString(t.locale, { day: 'numeric', month: 'short', timeZone: 'UTC' })

  return (
    <>
      <div className="page-head">
        <div>
          <h1>{t.assistantUsageTitle}</h1>
          <p className="muted">{t.assistantUsageIntro}</p>
        </div>
      </div>

      <div className="filter-chips" role="group" aria-label={t.usageRangeAria}>
        {RANGES.map((n) => (
          <button key={n} type="button" className="filter-chip" aria-pressed={days === n} onClick={() => setDays(n)}>
            {t.usageLastDays(n)}
          </button>
        ))}
      </div>

      {state.kind === 'loading' && <p role="status">{t.usageLoading}</p>}
      {state.kind === 'error' && (
        <div role="alert" className="error">
          {errorText(t, state.error, t.usageLoadError)}{' '}
          <button type="button" className="link" onClick={() => setAttempt((n) => n + 1)}>
            {t.tryAgain}
          </button>
        </div>
      )}
      {state.kind === 'ready' && <Usage usage={state.usage} date={date} />}
    </>
  )
}

function Usage({ usage, date }: { usage: AssistantUsage; date: (iso: string) => string }) {
  const t = useT()
  const { totals } = usage
  const latency = totals.avg_latency_ms === null ? t.none : t.usageSeconds((totals.avg_latency_ms / 1000).toFixed(1))
  return (
    <>
      <CountTable
        caption={t.assistantUsageTitle}
        head={t.usageKind}
        rows={[
          [t.usageAnswered, totals.messages],
          [t.usageErrors, totals.errors],
          [t.usageLimited, totals.limited],
          [t.usageSearched, totals.searched_mechanics],
          [t.usageNeedsLocation, totals.needs_location],
          [t.usageLatency, latency],
        ]}
      />
      <CountTable
        caption={t.usageByInput}
        head={t.usageKind}
        rows={Object.entries(usage.by_input).map(([k, n]) => [t.usageInputs[k] ?? k, n])}
      />
      <CountTable
        caption={t.usageByTopic}
        head={t.usageByTopic}
        rows={Object.entries(usage.by_topic).map(([k, n]) => [t.usageTopics[k] ?? k, n])}
      />
      <CountTable
        caption={t.usageByUrgency}
        head={t.usageByUrgency}
        rows={Object.entries(usage.by_urgency).map(([k, n]) => [t.usageUrgencies[k] ?? k, n])}
      />
      <h2>{t.usageByDay}</h2>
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
                <th scope="row">{date(d.date)}</th>
                <td>{d.messages}</td>
                <td>{d.errors}</td>
                <td>{d.limited}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  )
}

function CountTable({ caption, head, rows }: { caption: string; head: string; rows: [string, number | string][] }) {
  const t = useT()
  return (
    <>
      <h2>{caption}</h2>
      <div className="table-wrap">
        <table>
          <caption className="visually-hidden">{caption}</caption>
          <thead>
            <tr>
              <th scope="col">{head}</th>
              <th scope="col">{t.usageCount}</th>
            </tr>
          </thead>
          <tbody>
            {rows.map(([label, n]) => (
              <tr key={label}>
                <th scope="row">{label}</th>
                <td>{n}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </>
  )
}
