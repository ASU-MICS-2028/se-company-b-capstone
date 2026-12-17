import { Link } from 'react-router'
import { showCount } from '../../domain/roles'
import { useT } from '../../i18n/i18nContext'

export type Bar = { label: string; value: number | null; to?: string }

type Props = { title: string; bars: Bar[]; min?: number; unit?: string; icon?: string }

/**
 * Simple bars drawn with CSS, each with its number written beside it. A withheld count
 * (null, "fewer than 5") gets a striped stub. "Show as a table" gives the same numbers to
 * screen readers and anyone who prefers a table.
 */
export function BarChart({ title, bars, min = 5, unit = '', icon }: Props) {
  const t = useT()
  const top = Math.max(1, ...bars.map((b) => b.value ?? 0))
  return (
    <figure className="bar-chart" aria-label={title}>
      <figcaption>
        {icon && (
          <span className="chart-icon" aria-hidden="true">
            <svg viewBox="0 0 24 24">
              <path d={icon} />
            </svg>
          </span>
        )}
        {title}
      </figcaption>
      <ul className="bars" aria-hidden="true">
        {bars.map((b, i) => (
          <li key={b.label} style={{ '--i': i } as React.CSSProperties}>
            {b.to ? (
              <Link className="bar-label bar-link" to={b.to} tabIndex={-1}>
                {b.label}
              </Link>
            ) : (
              <span className="bar-label">{b.label}</span>
            )}
            <span className="bar-track">
              <span
                className={b.value === null ? 'bar withheld' : 'bar'}
                style={{ width: b.value === null ? '6%' : `${((b.value ?? 0) / top) * 100}%` }}
              />
            </span>
            <span className="bar-value">{b.value === null ? `<${min}` : b.value}</span>
          </li>
        ))}
      </ul>
      <details className="as-table">
        <summary>{t.showAsTable}</summary>
        <table>
          <caption className="visually-hidden">{title}</caption>
          <tbody>
            {bars.map((b) => (
              <tr key={b.label}>
                <th scope="row">{b.to ? <Link to={b.to}>{b.label}</Link> : b.label}</th>
                <td>
                  {showCount(b.value, t, min)}
                  {unit}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </details>
    </figure>
  )
}
