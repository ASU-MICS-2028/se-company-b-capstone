import { useEffect, useState, type FormEvent } from 'react'
import { Link } from 'react-router'
import { createMechanic, listNeighbourhoods, listServiceCategories } from '../../api/admin'
import { ApiError } from '../../api/client'
import { displayName, formatDate } from '../../domain/mechanics'
import {
  canCreate,
  draftErrors,
  EMPTY_DRAFT,
  MAX_RADIUS_KM,
  showPhone,
  toInput,
  type NewMechanicDraft,
} from '../../domain/newMechanic'
import type { Neighbourhood, NewMechanicResult, ServiceCategory } from '../../domain/types'
import { useAuth } from '../auth/authContext'
import { Loading } from '../common/Loading'
import { ToolIcon } from '../common/ToolIcon'

/** If this console talks to a backend without POST /admin/mechanics (#209), say so instead of failing quietly. */
export const NOT_CONNECTED =
  "Adding mechanics isn't connected yet. The screen is ready; the API for it is tracked in #162."

function messageFor(err: unknown): string {
  if (err instanceof ApiError) {
    if (err.status === 404 || err.status === 405) return NOT_CONNECTED
    return err.message
  }
  return 'Something went wrong. Please try again.'
}

/** Figma H6: create a listing. Every service starts self-reported, so drivers don't see it until assessed. */
export function AddMechanicPage() {
  const { session } = useAuth()
  const [draft, setDraft] = useState<NewMechanicDraft>(EMPTY_DRAFT)
  const [categories, setCategories] = useState<ServiceCategory[] | null>(null)
  const [areas, setAreas] = useState<Neighbourhood[] | null>(null)
  const [loadError, setLoadError] = useState(false)
  const [error, setError] = useState<string | null>(null)
  const [saving, setSaving] = useState(false)
  const [created, setCreated] = useState<NewMechanicResult | null>(null)

  useEffect(() => {
    let cancelled = false
    Promise.all([listServiceCategories(), listNeighbourhoods()]).then(
      ([c, n]) => {
        if (cancelled) return
        setCategories(c)
        setAreas(n)
      },
      () => !cancelled && setLoadError(true),
    )
    return () => {
      cancelled = true
    }
  }, [])

  const errors = draftErrors(draft)
  const set = (patch: Partial<NewMechanicDraft>) => setDraft({ ...draft, ...patch })

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!canCreate(draft) || !session) return
    setSaving(true)
    setError(null)
    try {
      setCreated(await createMechanic(session.token, toInput(draft)))
    } catch (err) {
      setError(messageFor(err))
      setSaving(false)
    }
  }

  if (created) return <InviteCreated result={created} ownerName={draft.ownerName.trim()} />
  if (loadError) {
    return (
      <p role="alert" className="error">
        Could not load the service and neighbourhood lists. Please refresh the page.
      </p>
    )
  }
  if (!categories || !areas) return <Loading label="Loading the form…" />

  return (
    <>
      <Link to="/listings" className="back">
        ← All listings
      </Link>
      <h1>Add a mechanic</h1>
      <p className="muted small page-intro">
        Create the listing for them. Every service starts as self-reported until you assess it, so they don't appear in
        driver searches yet.
      </p>

      {error && (
        <p role="alert" className="error">
          {error}
        </p>
      )}

      <form onSubmit={submit} noValidate>
        <div className="form-grid">
          <section className="side-card" aria-labelledby="owner-title">
            <h2 id="owner-title">Garage and owner</h2>
            <div className="field">
              <label htmlFor="garage">Garage name</label>
              <input id="garage" value={draft.name} maxLength={120} onChange={(e) => set({ name: e.target.value })} />
            </div>
            <div className="field">
              <label htmlFor="owner">Owner's name</label>
              <input
                id="owner"
                value={draft.ownerName}
                maxLength={120}
                onChange={(e) => set({ ownerName: e.target.value })}
              />
            </div>
            <div className="field">
              <label htmlFor="phone">Owner's phone</label>
              <div className="phone-input">
                <span aria-hidden="true">+233</span>
                <input
                  id="phone"
                  type="tel"
                  inputMode="tel"
                  placeholder="024 123 4567"
                  value={draft.ownerPhone}
                  aria-invalid={Boolean(errors.ownerPhone)}
                  aria-describedby="phone-help"
                  onChange={(e) => set({ ownerPhone: e.target.value })}
                />
              </div>
              <p id="phone-help" className={errors.ownerPhone ? 'field-error' : 'muted small'}>
                {errors.ownerPhone ?? 'We text their sign-in code to this number.'}
              </p>
            </div>
            <div className="field">
              <label htmlFor="area">Neighbourhood</label>
              <select id="area" value={draft.neighbourhood} onChange={(e) => set({ neighbourhood: e.target.value })}>
                <option value="">Choose…</option>
                {areas.map((a) => (
                  <option key={a.name} value={a.name}>
                    {a.name}
                  </option>
                ))}
              </select>
            </div>
            <div className="field">
              <label htmlFor="radius">Works within (km)</label>
              <input
                id="radius"
                type="number"
                inputMode="numeric"
                min={1}
                max={MAX_RADIUS_KM}
                value={draft.radiusKm}
                aria-invalid={Boolean(errors.radiusKm)}
                aria-describedby={errors.radiusKm ? 'radius-error' : undefined}
                onChange={(e) => set({ radiusKm: e.target.value })}
              />
              {errors.radiusKm && (
                <p id="radius-error" className="field-error">
                  {errors.radiusKm}
                </p>
              )}
            </div>
          </section>

          <section className="side-card" aria-labelledby="services-title">
            <h2 id="services-title">Services they say they offer</h2>
            <fieldset className="checklist">
              <legend className="visually-hidden">Services they say they offer</legend>
              {categories
                .filter((c) => c.searchable)
                .map((c) => (
                  <label key={c.id}>
                    <input
                      type="checkbox"
                      checked={draft.services.includes(c.id)}
                      onChange={(e) =>
                        set({
                          services: e.target.checked
                            ? [...draft.services, c.id]
                            : draft.services.filter((s) => s !== c.id),
                        })
                      }
                    />
                    {c.label}
                  </label>
                ))}
            </fieldset>
            {draft.services.length === 0 && <p className="muted small">Choose at least one.</p>}
            <div className="field">
              <label htmlFor="references">References</label>
              <input
                id="references"
                value={draft.references}
                maxLength={500}
                placeholder="e.g. 2 regular customers, contacts on file"
                onChange={(e) => set({ references: e.target.value })}
              />
              <p className="muted small">Check them before you assess anything.</p>
            </div>
          </section>
        </div>

        <div className="actions">
          <button type="submit" disabled={!canCreate(draft) || saving}>
            <ToolIcon name={saving ? 'gear' : 'wrench'} />
            {saving ? 'Creating…' : 'Create listing'}
          </button>
          <Link to="/listings" className="cancel-link">
            Cancel
          </Link>
        </div>
      </form>
    </>
  )
}

/** Figma H6s: the listing exists and the owner has a one-time code to set their password (M0). */
function InviteCreated({ result, ownerName }: { result: NewMechanicResult; ownerName: string }) {
  const { mechanic, invite } = result
  const [copied, setCopied] = useState(false)
  const phone = mechanic.owner_phone ? showPhone(mechanic.owner_phone) : null

  async function copy() {
    try {
      await navigator.clipboard.writeText(invite.code)
      setCopied(true)
    } catch {
      setCopied(false) // the code stays on screen to read out
    }
  }

  return (
    <>
      <Link to="/listings" className="back">
        ← All listings
      </Link>
      <h1>Listing created</h1>
      <p className="page-intro">
        {displayName(mechanic)} is saved. It stays out of driver search until you assess a service.
      </p>

      <section className="side-card invite-card" aria-labelledby="code-title">
        <h2 id="code-title">Sign-in code for {ownerName}</h2>
        <p className="invite-code" aria-label={`Code ${invite.code.split('').join(' ')}`}>
          {invite.code}
        </p>
        <p className="muted small">Valid until {formatDate(invite.expires_at.slice(0, 10))}. It works once.</p>
        <div className="actions">
          <button type="button" onClick={copy}>
            <ToolIcon name={copied ? 'check' : 'copy'} />
            {copied ? 'Copied' : 'Copy code'}
          </button>
        </div>
        <p role="status" className={invite.sms_sent ? 'small' : 'small field-error'}>
          {invite.sms_sent
            ? `We texted this code to ${phone ?? 'the owner'}. They enter it in the AutoCare app to set a password.`
            : `The text didn't go out. Give ${ownerName} this code by phone. They enter it in the AutoCare app to set a password.`}
        </p>
        <p className="muted small">This is the only time the code is shown. Copy it before you leave this page.</p>
      </section>

      <div className="actions">
        <Link to={`/mechanics/${encodeURIComponent(mechanic.id)}`} className="cancel-link">
          Open the listing
        </Link>
        <Link to="/listings" className="cancel-link">
          Back to all listings
        </Link>
      </div>
    </>
  )
}
