import { problemOf, problemText, serviceName, today, withVerification, type ServiceDraft } from '../../domain/assessment'
import type { Verification } from '../../domain/types'
import { useT } from '../../i18n/i18nContext'
import { AssessmentChip } from './StatusChips'

const OPTIONS: Verification[] = ['assessed', 'pending', 'self_reported']

type Props = {
  draft: ServiceDraft
  onChange: (next: ServiceDraft) => void
  disabled?: boolean
  changed?: boolean // only services the admin edited are checked
}

/** One service on the H2 screen: Assessed / Pending / Self-reported, and who, when and how. */
export function ServiceAssessmentCard({ draft, onChange, disabled, changed = true }: Props) {
  const t = useT()
  const name = serviceName(t, draft.category, draft.label)
  const problem = changed ? problemOf(draft) : null
  const id = `svc-${draft.category}`
  const errorId = `${id}-error`

  return (
    <fieldset className="service-card" disabled={disabled}>
      {/* The legend must be the fieldset's first child so screen readers name the group. */}
      <legend>{name}</legend>
      <div className="service-card-chip">
        <AssessmentChip status={draft.verification} />
      </div>

      <div className="segmented" role="radiogroup" aria-label={t.serviceAssessmentAria(name)}>
        {OPTIONS.map((option) => (
          <label key={option} className={draft.verification === option ? 'selected' : undefined}>
            <input
              type="radio"
              name={id}
              value={option}
              checked={draft.verification === option}
              onChange={() => onChange(withVerification(draft, option))}
            />
            {t.verificationLabels[option]}
          </label>
        ))}
      </div>

      {draft.verification === 'assessed' && (
        <div className="service-fields">
          <div className="field">
            <label htmlFor={`${id}-assessor`}>{t.assessor}</label>
            <input
              id={`${id}-assessor`}
              value={draft.assessor}
              maxLength={120}
              aria-invalid={problem === 'missing' && !draft.assessor.trim()}
              aria-describedby={problem ? errorId : undefined}
              onChange={(e) => onChange({ ...draft, assessor: e.target.value })}
            />
          </div>
          <div className="field">
            <label htmlFor={`${id}-date`}>{t.date}</label>
            <input
              id={`${id}-date`}
              type="date"
              max={today()}
              value={draft.assessedOn}
              aria-invalid={problem !== null && (problem === 'future' || !draft.assessedOn)}
              aria-describedby={problem ? errorId : undefined}
              onChange={(e) => onChange({ ...draft, assessedOn: e.target.value })}
            />
          </div>
          {problem && (
            <p id={errorId} className="field-error">
              <span aria-hidden="true">⚠ </span>
              {problemText(problem, t)}
            </p>
          )}
          <div className="field wide">
            <label htmlFor={`${id}-basis`}>{t.basis}</label>
            <input
              id={`${id}-basis`}
              value={draft.basis}
              maxLength={500}
              placeholder={t.basisPlaceholder}
              onChange={(e) => onChange({ ...draft, basis: e.target.value })}
            />
          </div>
        </div>
      )}
    </fieldset>
  )
}
