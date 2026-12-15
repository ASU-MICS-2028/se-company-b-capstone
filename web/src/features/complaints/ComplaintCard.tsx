import { useState } from 'react'
import { COMPLAINT_STATUS_LABELS, complaintRef } from '../../domain/complaints'
import { formatDate } from '../../domain/mechanics'
import type { Complaint } from '../../domain/types'
import { ToolIcon } from '../common/ToolIcon'

type Props = {
  complaint: Complaint
  busy: boolean
  onSaveResponse: (response: string) => void
  onDecide: (status: 'upheld' | 'dismissed') => void
  readOnly?: boolean // a Viewer reads complaints but can't act on them (#226)
}

/** One complaint (Figma H3): what the driver said, the mechanic's response, and the decision. */
export function ComplaintCard({ complaint: c, busy, onSaveResponse, onDecide, readOnly = false }: Props) {
  const [response, setResponse] = useState('')
  const open = c.status === 'open'
  // US-14: decide only after hearing the mechanic's side.
  const heard = Boolean(c.mechanic_response)
  const ref = complaintRef(c.id)
  const responseId = `response-${c.id}`

  return (
    <article className="complaint-card" aria-labelledby={`complaint-${c.id}`}>
      <header>
        <h2 id={`complaint-${c.id}`}>
          Complaint {ref} · {formatDate(c.created_at.slice(0, 10))}
        </h2>
        <span className={`chip complaint-${c.status}`}>{COMPLAINT_STATUS_LABELS[c.status]}</span>
      </header>

      <p>From a driver: “{c.description}”</p>

      <p className="eyebrow-label">Mechanic's response</p>
      {!c.mechanic_response && open && !readOnly && (
        <p className="muted small">Speak to the mechanic first, then record their side here.</p>
      )}
      {c.mechanic_response ? (
        <p>“{c.mechanic_response}”</p>
      ) : open && !readOnly ? (
        <div className="response-entry">
          <label htmlFor={responseId} className="visually-hidden">
            Mechanic's response to {ref}
          </label>
          <textarea
            id={responseId}
            rows={2}
            maxLength={2000}
            placeholder="Their side, in their words"
            value={response}
            onChange={(e) => setResponse(e.target.value)}
          />
          <button
            type="button"
            className="secondary"
            disabled={!response.trim() || busy}
            onClick={() => onSaveResponse(response.trim())}
          >
            <ToolIcon name="clipboard" />
            Save response
          </button>
        </div>
      ) : (
        <p className="muted">No response recorded.</p>
      )}

      {open ? (
        !readOnly && (
        <>
          <div className="actions">
            <button type="button" disabled={busy || !heard} onClick={() => onDecide('upheld')}>
              Uphold complaint
            </button>
            <button type="button" className="secondary" disabled={busy || !heard} onClick={() => onDecide('dismissed')}>
              Dismiss complaint
            </button>
          </div>
          {heard && <p className="muted small">Decide now that you've heard both sides.</p>}
        </>
        )
      ) : (
        c.resolved_at && (
          <p className="muted small">
            {COMPLAINT_STATUS_LABELS[c.status]} on {formatDate(c.resolved_at.slice(0, 10))}
          </p>
        )
      )}
    </article>
  )
}
