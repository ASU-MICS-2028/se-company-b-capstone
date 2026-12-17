import { useEffect, useState } from 'react'
import { useT } from '../../i18n/i18nContext'

/** Most answers arrive within this time; showing a spinner for them only makes the page blink. */
const SHOW_AFTER_MS = 350

/**
 * The console's loading state: a turning gear with a wrench (mechanic-inspired), with the
 * words beside it. It stays invisible for the first 350 ms, so a fast answer never flashes a
 * spinner, then fades in. With "reduce motion" on, the gear pulses gently instead of turning.
 * The words are always there for screen readers.
 */
export function Loading({ label }: { label?: string }) {
  const t = useT()
  const [visible, setVisible] = useState(false)
  useEffect(() => {
    const timer = setTimeout(() => setVisible(true), SHOW_AFTER_MS)
    return () => clearTimeout(timer)
  }, [])
  return (
    <div className={visible ? 'loading shown' : 'loading'} role="status">
      <svg className="loading-gear" viewBox="0 0 48 48" width="40" height="40" aria-hidden="true">
        <g className="gear">
          <circle cx="24" cy="24" r="15" fill="none" stroke="currentColor" strokeWidth="6" strokeDasharray="5.9 5.9" />
          <circle cx="24" cy="24" r="11" fill="none" stroke="currentColor" strokeWidth="5" />
          <circle cx="24" cy="24" r="3.5" fill="currentColor" />
        </g>
        <path
          className="wrench"
          d="M36.5 30.5a5 5 0 0 1-6.6 6.2L21 45.6a2.2 2.2 0 0 1-3.1-3.1l8.9-8.9a5 5 0 0 1 6.2-6.6l-3 3 .6 2.5 2.5.6z"
          fill="currentColor"
        />
      </svg>
      <span>{label ?? t.loading}</span>
    </div>
  )
}

/** Grey placeholder rows while a table loads, so the page doesn't jump when data arrives. */
export function SkeletonRows({ rows = 4 }: { rows?: number }) {
  return (
    <div className="skeleton" aria-hidden="true">
      {Array.from({ length: rows }, (_, i) => (
        <div key={i} className="skeleton-row" style={{ animationDelay: `${i * 80}ms` }} />
      ))}
    </div>
  )
}

type EmptyProps = { title: string; children?: React.ReactNode; illustration?: string }

/** A friendly empty state with a Storyset illustration (or a small toolbox if it's missing). */
export function EmptyState({ title, children, illustration = 'empty' }: EmptyProps) {
  const [missing, setMissing] = useState(false)
  return (
    <div className="empty-state">
      {missing ? (
        <svg viewBox="0 0 48 48" width="44" height="44" aria-hidden="true">
          <rect x="6" y="18" width="36" height="22" rx="3" fill="none" stroke="currentColor" strokeWidth="2.5" />
          <path d="M18 18v-4a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v4M6 27h36M21 27v4h6v-4" fill="none" stroke="currentColor" strokeWidth="2.5" />
        </svg>
      ) : (
        <img
          className="empty-illustration"
          src={`/illustrations/${illustration}.svg`}
          alt=""
          onError={() => setMissing(true)}
        />
      )}
      <p className="empty-title">{title}</p>
      {children && <p className="muted small">{children}</p>}
    </div>
  )
}
