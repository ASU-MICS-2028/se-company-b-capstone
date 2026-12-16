import { useState } from 'react'
import { Link, useParams } from 'react-router'
import { getMechanic, updateAssessment, updateAvailability } from '../../api/admin'
import { ApiError } from '../../api/client'
import {
  buildAssessment,
  canSave,
  changedDrafts,
  describeChange,
  historyLabels,
  isSuspended,
  reinstateInput,
  saveTitle,
  summarize,
  suspendInput,
  toDrafts,
  VERIFICATION_LABELS,
  type ServiceDraft,
} from '../../domain/assessment'
import { displayName, formatDate } from '../../domain/mechanics'
import type { AdminMechanic, AssessmentInput } from '../../domain/types'
import { canChange } from '../../domain/roles'
import { useAuth } from '../auth/authContext'
import { Loading } from '../common/Loading'
import { useToast } from '../common/useToast'
import { AvailabilityCard } from './AvailabilityCard'
import { ConfirmDialog } from './ConfirmDialog'
import { MoreMenu } from './MoreMenu'
import { AssessmentChip, DemoTag } from './StatusChips'
import { ServiceAssessmentCard } from './ServiceAssessmentCard'
import { SuspendDialog } from './SuspendDialog'
import { useMechanic } from './useMechanic'
import { ToolIcon } from '../common/ToolIcon'

const message = (err: unknown) => (err instanceof ApiError ? err.message : 'Something went wrong. Please try again.')

/** Figma H2 / H2s / H4: one listing, its assessment by service, availability and history (US-12). */
export function MechanicDetailPage() {
  const { id = '' } = useParams()
  const { state, reload, replace } = useMechanic(id)
  const { toast, showToast } = useToast()

  if (state.kind === 'loading') return <Loading label="Loading listing…" />
  if (state.kind === 'error') {
    return (
      <div role="alert" className="error">
        {state.notFound ? 'This listing does not exist.' : state.message}{' '}
        {state.notFound ? <Link to="/listings">Back to listings</Link> : <button type="button" className="link" onClick={reload}>Try again</button>}
      </div>
    )
  }
  // `key` restarts the editor whenever a save returns a new version of the listing.
  return (
    <>
      <Editor
        key={JSON.stringify(state.mechanic)}
        mechanic={state.mechanic}
        onSaved={(updated, done) => {
          replace(updated)
          showToast(done)
        }}
      />
      {toast}
    </>
  )
}

type EditorProps = {
  mechanic: AdminMechanic
  onSaved: (m: AdminMechanic, toast: string) => void
}

function Editor({ mechanic: m, onSaved }: EditorProps) {
  const { session } = useAuth()
  const token = session?.token ?? ''
  const [original] = useState<ServiceDraft[]>(() => toDrafts(m))
  const [drafts, setDrafts] = useState<ServiceDraft[]>(original)
  const [busy, setBusy] = useState<null | 'save' | 'suspend' | 'reinstate' | 'availability'>(null)
  const [error, setError] = useState<string | null>(null)
  // Only actions that change what drivers see are confirmed: save, suspend, lift suspension.
  const [dialog, setDialog] = useState<null | 'save' | 'suspend' | 'reinstate'>(null)
  const suspended = isSuspended(m)
  const changed = changedDrafts(original, drafts)

  async function send(kind: 'save' | 'suspend' | 'reinstate', body: AssessmentInput, done: string) {
    setBusy(kind)
    setError(null)
    try {
      const updated = await updateAssessment(token, m.id, body)
      onSaved(updated, done)
    } catch (err) {
      setError(message(err))
      setBusy(null)
    }
  }

  function save() {
    const done =
      changed.length === 1
        ? `Saved. ${changed[0].label} is now ${VERIFICATION_LABELS[changed[0].verification]}.`
        : 'Saved. The assessment is updated and search reflects it.'
    void send('save', buildAssessment(m, original, drafts), done)
  }

  async function setAvailability(status: 'available' | 'busy' | 'unavailable') {
    setBusy('availability')
    setError(null)
    try {
      await updateAvailability(token, m.id, status)
      // Fetch again so the new status and its time come from the server.
      onSaved(await getMechanic(token, m.id), 'Availability updated. Drivers see the new status now.')
    } catch (err) {
      setError(message(err))
      setBusy(null)
    }
  }

  const editable = canChange(session?.user)
  const labels = historyLabels(m)
  const name = displayName(m)
  const subline = [m.neighbourhood, `works within ${m.service_radius_km} km`, m.contact.phone ?? 'contact through the demo dialog']

  return (
    <>
      <Link to="/listings" className="back">
        ← All listings
      </Link>

      <div className="detail-head">
        <div>
          <h1>
            {name} {m.is_demo && <DemoTag />}
          </h1>
          <p className="muted">{subline.join(' · ')}</p>
          <Link to={`/mechanics/${encodeURIComponent(m.id)}/complaints`} className="small">
            View complaints
          </Link>
        </div>
        <div className="head-actions">
          <AssessmentChip status={m.assessment_status} />
          <MoreMenu
            items={suspended || !editable ? [] : [{ label: 'Suspend listing…', danger: true, onSelect: () => setDialog('suspend') }]}
          />
        </div>
      </div>

      {suspended && (
        <div className="suspended-banner" role="status">
          <p>
            <strong>Suspended.</strong> {m.suspension_reason} Drivers can't find this listing or open its profile.
          </p>
          {editable && (
            <button
              type="button"
              className="secondary"
              disabled={busy !== null}
              onClick={() => setDialog('reinstate')}
            >
              Lift suspension
            </button>
          )}
        </div>
      )}

      {error && (
        <p role="alert" className="error">
          {error}
        </p>
      )}

      <div className="detail-grid">
        <section aria-labelledby="assessment-title">
          <h2 id="assessment-title">Assessment by service</h2>
          <p className="muted small">
            A service is only "Assessed" once someone has checked the work in person. Assessor and date are required.
          </p>

          {drafts.length === 0 && <p className="empty">This listing has no services yet.</p>}
          {drafts.map((d, i) => (
            <ServiceAssessmentCard
              key={d.category}
              draft={d}
              changed={changed.includes(d)}
              disabled={busy !== null || !editable}
              onChange={(next) => setDrafts(drafts.map((x, j) => (j === i ? next : x)))}
            />
          ))}

          {editable && (
          <div className="actions">
            <button type="button" disabled={!canSave(original, drafts) || busy !== null} onClick={() => setDialog('save')}>
              <ToolIcon name="wrench" />
              Save assessment
            </button>
            {changed.length > 0 && (
              <button type="button" className="link" disabled={busy !== null} onClick={() => setDrafts(original)}>
                Discard changes
              </button>
            )}
          </div>
          )}
        </section>

        <aside>
          <AvailabilityCard
            availability={m.availability}
            busy={busy === 'availability'}
            onUpdate={setAvailability}
            readOnly={!editable}
          />

          <section aria-labelledby="history-title">
            <h2 id="history-title">Change history</h2>
            {m.history.length === 0 && <p className="muted small">No changes recorded yet.</p>}
            <ol className="history">
              {m.history.map((c, i) => (
                <li key={`${c.changed_at}-${c.field}-${i}`}>
                  <span className="muted small">
                    {formatDate(c.changed_at.slice(0, 10))} ·{' '}
                    {c.actor_id === null ? 'System' : c.actor_id === session?.user.id ? 'You' : `Staff #${c.actor_id}`}
                  </span>
                  <span>{describeChange(c, labels)}</span>
                </li>
              ))}
            </ol>
          </section>
        </aside>
      </div>

      {dialog === 'save' && (
        <ConfirmDialog
          title={saveTitle(changed)}
          confirmLabel="Save assessment"
          busyLabel="Saving…"
          busy={busy === 'save'}
          onConfirm={save}
          onCancel={() => setDialog(null)}
        >
          <ul className="summary">
            {changed.map((d) => (
              <li key={d.category}>{summarize(d)}</li>
            ))}
          </ul>
          <p>Drivers see the change in search straight away.</p>
        </ConfirmDialog>
      )}

      {dialog === 'suspend' && (
        <SuspendDialog
          name={name}
          busy={busy === 'suspend'}
          onCancel={() => setDialog(null)}
          onConfirm={(reason) => send('suspend', suspendInput(reason), `${name} is suspended and hidden from search.`)}
        />
      )}

      {dialog === 'reinstate' && (
        <ConfirmDialog
          title={`Lift the suspension on ${name}?`}
          confirmLabel="Lift suspension"
          busyLabel="Lifting…"
          busy={busy === 'reinstate'}
          onConfirm={() => send('reinstate', reinstateInput(m), `${name} is back in search.`)}
          onCancel={() => setDialog(null)}
        >
          <p>They appear in search again, and drivers can open their profile.</p>
        </ConfirmDialog>
      )}

    </>
  )
}
