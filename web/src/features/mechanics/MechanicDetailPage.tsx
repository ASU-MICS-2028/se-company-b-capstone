import { useState } from 'react'
import { Link, useParams } from 'react-router'
import { getMechanic, updateAssessment, updateAvailability } from '../../api/admin'
import {
  buildAssessment,
  canSave,
  changedDrafts,
  describeChange,
  historyLabels,
  isSuspended,
  reinstateInput,
  saveTitle,
  serviceName,
  summarize,
  suspendInput,
  toDrafts,
  type ServiceDraft,
} from '../../domain/assessment'
import { displayName, formatDate } from '../../domain/mechanics'
import type { AdminMechanic, AssessmentInput } from '../../domain/types'
import { errorText } from '../../i18n/errors'
import { useT } from '../../i18n/i18nContext'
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

/** Figma H2 / H2s / H4: one listing, its assessment by service, availability and history (US-12). */
export function MechanicDetailPage() {
  const t = useT()
  const { id = '' } = useParams()
  const { state, reload, replace } = useMechanic(id)
  const { toast, showToast } = useToast()

  if (state.kind === 'loading') return <Loading label={t.loadingListing} />
  if (state.kind === 'error') {
    return (
      <div role="alert" className="error">
        {state.notFound ? t.listingNotFound : errorText(t, state.error, t.loadListingError)}{' '}
        {state.notFound ? (
          <Link to="/listings">{t.backToListings}</Link>
        ) : (
          <button type="button" className="link" onClick={reload}>
            {t.tryAgain}
          </button>
        )}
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
  const t = useT()
  const { session } = useAuth()
  const token = session?.token ?? ''
  const [original] = useState<ServiceDraft[]>(() => toDrafts(m))
  const [drafts, setDrafts] = useState<ServiceDraft[]>(original)
  const [busy, setBusy] = useState<null | 'save' | 'suspend' | 'reinstate' | 'availability'>(null)
  const [error, setError] = useState<unknown>(null)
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
      setError(err ?? new Error('unknown'))
      setBusy(null)
    }
  }

  function save() {
    const done =
      changed.length === 1
        ? t.savedOne(serviceName(t, changed[0].category, changed[0].label), t.verificationLabels[changed[0].verification])
        : t.savedMany
    void send('save', buildAssessment(m, original, drafts), done)
  }

  async function setAvailability(status: 'available' | 'busy' | 'unavailable') {
    setBusy('availability')
    setError(null)
    try {
      await updateAvailability(token, m.id, status)
      // Fetch again so the new status and its time come from the server.
      onSaved(await getMechanic(token, m.id), t.availabilityUpdated)
    } catch (err) {
      setError(err ?? new Error('unknown'))
      setBusy(null)
    }
  }

  const editable = canChange(session?.user)
  const labels = historyLabels(m)
  const name = displayName(m)
  const subline = [
    m.neighbourhood,
    t.worksWithin(m.service_radius_km.toLocaleString(t.locale)),
    m.contact.phone ?? t.contactViaDemo,
  ]

  return (
    <>
      <Link to="/listings" className="back">
        {t.allListings}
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
            items={suspended || !editable ? [] : [{ label: t.suspendListingMenu, danger: true, onSelect: () => setDialog('suspend') }]}
          />
        </div>
      </div>

      {suspended && (
        <div className="suspended-banner" role="status">
          <p>
            <strong>{t.suspendedLead}</strong> {m.suspension_reason} {t.suspendedTail}
          </p>
          {editable && (
            <button
              type="button"
              className="secondary"
              disabled={busy !== null}
              onClick={() => setDialog('reinstate')}
            >
              {t.liftSuspension}
            </button>
          )}
        </div>
      )}

      {error !== null && (
        <p role="alert" className="error">
          {errorText(t, error)}
        </p>
      )}

      <div className="detail-grid">
        <section aria-labelledby="assessment-title">
          <h2 id="assessment-title">{t.assessmentTitle}</h2>
          <p className="muted small">{t.assessmentHelp}</p>

          {drafts.length === 0 && <p className="empty">{t.noServices}</p>}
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
              {t.saveAssessment}
            </button>
            {changed.length > 0 && (
              <button type="button" className="link" disabled={busy !== null} onClick={() => setDrafts(original)}>
                {t.discardChanges}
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
            <h2 id="history-title">{t.historyTitle}</h2>
            {m.history.length === 0 && <p className="muted small">{t.noHistory}</p>}
            <ol className="history">
              {m.history.map((c, i) => (
                <li key={`${c.changed_at}-${c.field}-${i}`}>
                  <span className="muted small">
                    {formatDate(c.changed_at.slice(0, 10), t)} ·{' '}
                    {c.actor_deleted ? t.actorDeleted : c.actor_id === null ? t.actorSystem : c.actor_id === session?.user.id ? t.actorYou : t.actorAdmin(c.actor_id)}
                  </span>
                  <span>{c.actor_deleted ? t.changeDetailsRemoved : describeChange(c, labels, t)}</span>
                </li>
              ))}
            </ol>
          </section>
        </aside>
      </div>

      {dialog === 'save' && (
        <ConfirmDialog
          title={saveTitle(changed, t)}
          confirmLabel={t.saveAssessment}
          busyLabel={t.saving}
          busy={busy === 'save'}
          onConfirm={save}
          onCancel={() => setDialog(null)}
        >
          <ul className="summary">
            {changed.map((d) => (
              <li key={d.category}>{summarize(d, t)}</li>
            ))}
          </ul>
          <p>{t.driversSeeChange}</p>
        </ConfirmDialog>
      )}

      {dialog === 'suspend' && (
        <SuspendDialog
          name={name}
          busy={busy === 'suspend'}
          onCancel={() => setDialog(null)}
          onConfirm={(reason) => send('suspend', suspendInput(reason), t.suspendedToast(name))}
        />
      )}

      {dialog === 'reinstate' && (
        <ConfirmDialog
          title={t.liftTitle(name)}
          confirmLabel={t.liftSuspension}
          busyLabel={t.lifting}
          busy={busy === 'reinstate'}
          onConfirm={() => send('reinstate', reinstateInput(m), t.reinstatedToast(name))}
          onCancel={() => setDialog(null)}
        >
          <p>{t.liftBody}</p>
        </ConfirmDialog>
      )}

    </>
  )
}
