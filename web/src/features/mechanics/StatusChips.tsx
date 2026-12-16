import { ASSESSMENT_LABELS, ASSESSMENT_SYMBOLS, LISTING_LABELS, type ListingState } from '../../domain/mechanics'
import type { AssessmentStatus } from '../../domain/types'

// Small display pieces shared by the table and (next PR) the detail page.

export function AssessmentChip({ status }: { status: AssessmentStatus }) {
  return (
    <span className={`chip chip-${status}`}>
      <span aria-hidden="true">{ASSESSMENT_SYMBOLS[status]}</span> {ASSESSMENT_LABELS[status]}
    </span>
  )
}

export function ListingChip({ state }: { state: ListingState }) {
  return <span className={`chip listing-${state}`}>{LISTING_LABELS[state]}</span>
}

/** Demo records are fictional (D-007) and must always be labelled. */
export function DemoTag() {
  return (
    <span className="tag-demo" title="Fictional demo record">
      DEMO
    </span>
  )
}
