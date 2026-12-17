import { useT } from '../../i18n/i18nContext'
import { ToolIcon } from './ToolIcon'

type Props = { page: number; pageSize: number; total: number; onPage: (page: number) => void }

/** "Showing 11–20 of 34" with Previous and Next. Always shown, so people know where they are. */
export function Pager({ page, pageSize, total, onPage }: Props) {
  const t = useT()
  const pages = Math.max(1, Math.ceil(total / pageSize))
  const from = total === 0 ? 0 : (page - 1) * pageSize + 1
  const to = Math.min(total, page * pageSize)
  return (
    <nav className="pager" aria-label={t.pagerAria}>
      <span className="muted small" aria-live="polite">
        {t.showingRange(from, to, total)}
      </span>
      <div className="pager-buttons">
        <button type="button" className="secondary" disabled={page <= 1} onClick={() => onPage(page - 1)}>
          <ToolIcon name="left" />
          {t.previous}
        </button>
        <span className="small">{t.pageOf(page, pages)}</span>
        <button type="button" className="secondary" disabled={page >= pages} onClick={() => onPage(page + 1)}>
          {t.next}
          <ToolIcon name="right" />
        </button>
      </div>
    </nav>
  )
}
