import { useState } from 'react'
import { Link, useParams } from 'react-router'
import { recordComplaint, updateAssessment, updateComplaint } from '../../api/admin'
import { ApiError } from '../../api/client'
import { isSuspended, reinstateInput, suspendInput } from '../../domain/assessment'
import { complaintRef, sortComplaints } from '../../domain/complaints'
import { displayName } from '../../domain/mechanics'
import type { AdminMechanic } from '../../domain/types'
import { canChange } from '../../domain/roles'
import { useAuth } from '../auth/authContext'
import { EmptyState, Loading } from '../common/Loading'
import { useToast } from '../common/useToast'
import { ConfirmDialog } from '../mechanics/ConfirmDialog'
import { MoreMenu } from '../mechanics/MoreMenu'
import { DemoTag } from '../mechanics/StatusChips'
import { SuspendDialog } from '../mechanics/SuspendDialog'
import { useMechanic } from '../mechanics/useMechanic'
import { ComplaintCard } from './ComplaintCard'
import { useComplaints } from './useComplaints'
import { ToolIcon } from '../common/ToolIcon'

const message = (err: unknown) => (err instanceof ApiError ? err.message : 'Something went wrong. Please try again.')

type Pending =
  | { kind: 'decide'; id: number; status: 'upheld' | 'dismissed' }
  | { kind: 'suspend' }
  | { kind: 'reinstate' }

/** Figma H3 / H3c: complaints for one listing (US-14). */
export function ComplaintsPage() {
  const { id = '' } = useParams()
  const { session } = useAuth()
  const editable = canChange(session?.user)
  const token = session?.token ?? ''
  const listing = useMechanic(id)
  const complaints = useComplaints(id)
  const { toast, showToast } = useToast()
  const [draft, setDraft] = useState('')
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [pending, setPending] = useState<Pending | null>(null)

  async function run(action: () => Promise<string>) {
    setBusy(true)
    setError(null)
    try {
      showToast(await action())
      setPending(null)
    } catch (err) {
      setError(message(err))
    } finally {
      setBusy(false)
    }
  }

  if (listing.state.kind === 'loading') return <Loading label="Loading complaints…" />
  if (listing.state.kind === 'error') {
    return (
      <div role="alert" className="error">
        {listing.state.notFound ? 'This listing does not exist.' : message(listing.state.error)}{' '}
        <Link to="/complaints">Back to complaints</Link>
      </div>
    )
  }

  const m: AdminMechanic = listing.state.mechanic
  const name = displayName(m)
  const suspended = isSuspended(m)

  const record = () =>
    run(async () => {
      const created = await recordComplaint(token, m.id, draft.trim())
      setDraft('')
      complaints.reload()
      return `Complaint ${complaintRef(created.id)} recorded. Status: Open.`
    })

  const saveResponse = (complaintId: number, response: string) =>
    run(async () => {
      await updateComplaint(token, complaintId, { mechanic_response: response })
      complaints.reload()
      return `Response added to complaint ${complaintRef(complaintId)}.`
    })

  const changeListing = (body: Parameters<typeof updateAssessment>[2], done: string) =>
    run(async () => {
      listing.replace(await updateAssessment(token, m.id, body))
      return done
    })

  return (
    <>
      <Link to={`/mechanics/${encodeURIComponent(m.id)}`} className="back">
        ← {name}
      </Link>

      <div className="detail-head">
        <h1>
          Complaints · {name} {m.is_demo && <DemoTag />}
        </h1>
        <MoreMenu
          items={
            suspended || !editable
              ? []
              : [{ label: 'Suspend listing…', danger: true, onSelect: () => setPending({ kind: 'suspend' }) }]
          }
        />
      </div>

      {suspended && (
        <div className="notice-warn" role="status">
          <span aria-hidden="true">⚠</span>
          <p>
            This listing is suspended{m.suspension_reason ? `: ${m.suspension_reason}` : ''}. Drivers can't see it in
            search, and its profile link shows "This listing isn't available".
          </p>
          {editable && (
            <button type="button" className="secondary" disabled={busy} onClick={() => setPending({ kind: 'reinstate' })}>
              Lift suspension
            </button>
          )}
        </div>
      )}

      <p className="muted page-intro">
        Drivers report problems to Nkenten by phone or WhatsApp. Record what they said, get the mechanic's side, then
        decide.
      </p>

      {error && (
        <p role="alert" className="error">
          {error}
        </p>
      )}

      {complaints.state.kind === 'loading' && <Loading label="Loading complaints…" />}
      {complaints.state.kind === 'error' && (
        <div role="alert" className="error">
          {complaints.state.message}{' '}
          <button type="button" className="link" onClick={complaints.reload}>
            Try again
          </button>
        </div>
      )}
      {complaints.state.kind === 'ready' && complaints.state.items.length === 0 && (
        <EmptyState title="No complaints about this listing">Nice and quiet.</EmptyState>
      )}
      {complaints.state.kind === 'ready' &&
        sortComplaints(complaints.state.items).map((c) => (
          <ComplaintCard
            key={c.id}
            complaint={c}
            busy={busy}
            onSaveResponse={(response) => saveResponse(c.id, response)}
            onDecide={(status) => setPending({ kind: 'decide', id: c.id, status })}
            readOnly={!editable}
          />
        ))}

      {editable && (
      <section className="complaint-card" aria-labelledby="record-title">
        <h2 id="record-title">Record a new complaint</h2>
        <label htmlFor="new-complaint">What happened</label>
        <textarea
          id="new-complaint"
          rows={3}
          maxLength={2000}
          placeholder="Describe it in the driver's words"
          value={draft}
          onChange={(e) => setDraft(e.target.value)}
        />
        <div className="actions">
          <button type="button" disabled={!draft.trim() || busy} onClick={record}>
            <ToolIcon name="clipboard" />
            Record complaint
          </button>
        </div>
      </section>
      )}

      {pending?.kind === 'decide' && (
        <ConfirmDialog
          title={`${pending.status === 'upheld' ? 'Uphold' : 'Dismiss'} complaint ${complaintRef(pending.id)}?`}
          confirmLabel={pending.status === 'upheld' ? 'Uphold complaint' : 'Dismiss complaint'}
          busyLabel="Saving…"
          busy={busy}
          onConfirm={() =>
            run(async () => {
              await updateComplaint(token, pending.id, { status: pending.status })
              complaints.reload()
              return `Complaint ${complaintRef(pending.id)} ${pending.status}.`
            })
          }
          onCancel={() => setPending(null)}
        >
          <p>
            {pending.status === 'upheld'
              ? `It stays on ${name}'s record. Upholding doesn't suspend the listing; use Suspend listing if that's warranted.`
              : 'The complaint is closed and stays in the history.'}
          </p>
        </ConfirmDialog>
      )}

      {pending?.kind === 'suspend' && (
        <SuspendDialog
          name={name}
          busy={busy}
          onCancel={() => setPending(null)}
          onConfirm={(reason) => changeListing(suspendInput(reason), `${name} is suspended and hidden from search.`)}
        />
      )}

      {pending?.kind === 'reinstate' && (
        <ConfirmDialog
          title={`Lift the suspension on ${name}?`}
          confirmLabel="Lift suspension"
          busyLabel="Lifting…"
          busy={busy}
          onConfirm={() => changeListing(reinstateInput(m), `${name} is back in search.`)}
          onCancel={() => setPending(null)}
        >
          <p>They appear in search again, and drivers can open their profile.</p>
        </ConfirmDialog>
      )}

      {toast}
    </>
  )
}
