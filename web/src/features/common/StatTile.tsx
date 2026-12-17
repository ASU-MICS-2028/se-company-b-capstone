import { Link } from 'react-router'
import { CountUp } from './CountUp'
import { useT } from '../../i18n/i18nContext'

type Props = {
  label: string
  value: number | null
  min?: number
  icon: string
  tone: 'teal' | 'amber' | 'green' | 'rust'
  to?: string // where to see the details behind the number
  linkLabel?: string
}

/** A coloured number tile with an icon. A withheld count (null) reads "fewer than 5". */
export function StatTile({ label, value, min = 5, icon, tone, to, linkLabel }: Props) {
  const t = useT()
  return (
    <div className={`stat-tile tone-${tone}${to ? ' clickable' : ''}`}>
      <span className="tile-icon" aria-hidden="true">
        <svg viewBox="0 0 24 24">
          <path d={icon} />
        </svg>
      </span>
      <dt>{label}</dt>
      <dd>{value === null ? <span className="withheld-text">{t.fewerThan(min)}</span> : <CountUp value={value} />}</dd>
      {to && (
        <Link to={to} className="tile-link">
          {linkLabel ?? t.seeDetails} <span aria-hidden="true">→</span>
        </Link>
      )}
    </div>
  )
}
