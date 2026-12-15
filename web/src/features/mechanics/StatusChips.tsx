import { ASSESSMENT_SYMBOLS, type ListingState } from '../../domain/mechanics'
import type { AssessmentStatus } from '../../domain/types'
import { useT } from '../../i18n/i18nContext'

// Small display pieces shared by the table and the detail page.

export function AssessmentChip({ status }: { status: AssessmentStatus }) {
  const t = useT()
  return (
    <span className={`chip chip-${status}`}>
      <span aria-hidden="true">{ASSESSMENT_SYMBOLS[status]}</span> {t.assessmentLabels[status]}
    </span>
  )
}

export function ListingChip({ state }: { state: ListingState }) {
  const t = useT()
  return <span className={`chip listing-${state}`}>{t.listingLabels[state]}</span>
}

/** Demo records are fictional (D-007) and must always be labelled. */
export function DemoTag() {
  const t = useT()
  return (
    <span className="tag-demo" title={t.demoTitle}>
      {t.demoTag}
    </span>
  )
}
