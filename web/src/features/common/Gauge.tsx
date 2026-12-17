import { Link } from 'react-router'
import { CountUp } from './CountUp'
import { useT } from '../../i18n/i18nContext'

type Props = {
  label: string
  value: number
  total?: number
  caption: string
  tone?: 'ok' | 'warn' | 'alert'
  to?: string
}

/**
 * A dashboard gauge, like a car's fuel gauge. The needle and arc show a share of `total`;
 * the number and caption are always written out, so nothing depends on colour or the drawing.
 */
export function Gauge({ label, value, total, caption, tone = 'ok', to }: Props) {
  const t = useT()
  const share = total ? Math.min(1, Math.max(0, value / total)) : value > 0 ? 1 : 0
  const angle = -90 + share * 180 // -90° is empty (left), 90° is full (right)
  const arc = Math.PI * 40 // length of the half circle, radius 40
  return (
    <section className={`gauge-card tone-${tone}${to ? ' clickable' : ''}`} aria-label={label}>
      <svg viewBox="0 0 100 58" className="gauge" aria-hidden="true">
        <path d="M10 50a40 40 0 0 1 80 0" className="gauge-track" />
        <path d="M10 50a40 40 0 0 1 80 0" className="gauge-fill" strokeDasharray={`${share * arc} ${arc}`} />
        <g className="gauge-needle" style={{ transform: `rotate(${angle}deg)` }}>
          <line x1="50" y1="50" x2="50" y2="18" />
        </g>
        <circle cx="50" cy="50" r="4" className="gauge-hub" />
      </svg>
      <p className="gauge-value">
        <CountUp value={value} />
        {total !== undefined && <span className="gauge-total"> {t.ofTotal(total.toLocaleString(t.locale))}</span>}
      </p>
      <h2 className="gauge-label">{label}</h2>
      <p className="muted small">{caption}</p>
      {to && (
        <Link to={to} className="tile-link">
          {t.seeThem} <span aria-hidden="true">→</span>
        </Link>
      )}
    </section>
  )
}
