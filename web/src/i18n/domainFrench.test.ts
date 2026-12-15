import { describe, expect, it } from 'vitest'
import { describeChange, saveTitle, summarize, type ServiceDraft } from '../domain/assessment'
import { availabilityLabel, formatDate, timeAgo } from '../domain/mechanics'
import { ApiError } from '../api/client'
import { errorText } from './errors'
import { en } from './en'
import { fr } from './fr'

const NOW = new Date('2026-12-06T10:00:00Z')
const draft = (overrides: Partial<ServiceDraft> = {}): ServiceDraft => ({
  category: 'battery_electrical',
  label: 'Battery and electrical',
  verification: 'assessed',
  assessor: 'Efua Owusu',
  assessedOn: '2026-12-06',
  basis: '',
  ...overrides,
})

describe('French display rules', () => {
  it('formats dates the French way', () => {
    expect(formatDate('2026-11-15', fr)).toBe('15 nov. 2026')
  })

  it('says how long ago in French', () => {
    expect(timeAgo('2026-12-06T07:00:00Z', NOW, fr)).toBe('il y a 3\u00a0h')
    expect(timeAgo('2026-12-04T10:00:00Z', NOW, fr)).toBe('il y a 2\u00a0jours')
  })

  it('labels availability in French', () => {
    expect(
      availabilityLabel({ status: 'busy', reported_status: 'busy', reported_at: '2026-12-06T09:30:00Z' }, NOW, fr),
    ).toBe('Occupé · signalé il y a 30\u00a0min')
    expect(availabilityLabel({ status: 'unknown', reported_status: null, reported_at: null }, NOW, fr)).toBe(
      'Disponibilité inconnue',
    )
  })

  it('names known services in French and keeps unknown ones as sent', () => {
    expect(summarize(draft(), fr)).toBe('Batterie et électricité\u00a0: évalué par Efua Owusu, le 6 déc. 2026')
    expect(summarize(draft({ category: 'new_thing', label: 'New thing', verification: 'pending' }), fr)).toBe(
      'New thing\u00a0: En attente',
    )
  })

  it('asks the save question in French', () => {
    expect(saveTitle([draft()], fr)).toBe('Marquer Batterie et électricité comme «\u00a0Évalué\u00a0»\u00a0?')
    expect(saveTitle([draft(), draft()], fr)).toBe('Enregistrer 2 modifications\u00a0?')
  })

  it('describes history in French', () => {
    const change = { field: 'assessment_status', old_value: 'pending', new_value: 'assessed', actor_id: 1, changed_at: '' }
    expect(describeChange(change, {}, fr)).toBe('Statut\u00a0: Évaluation en attente → Évalué par Nkenten')
    expect(
      describeChange({ ...change, field: 'services.battery_electrical.assessor', old_value: null, new_value: 'Efua' }, {}, fr),
    ).toBe('Batterie et électricité (évalué par)\u00a0: aucun → Efua')
  })

  it('keeps English history wording unchanged', () => {
    const change = { field: 'services.battery_electrical.assessed_on', old_value: null, new_value: '2026-12-06', actor_id: 1, changed_at: '' }
    expect(describeChange(change, { battery_electrical: 'Battery and electrical' }, en)).toBe(
      'Battery and electrical assessed on: none → 2026-12-06',
    )
  })
})

describe('error text', () => {
  const notFound = new ApiError(404, 'not_found', 'Mechanic not found')

  it('shows the server message in English', () => {
    expect(errorText(en, notFound)).toBe('Mechanic not found')
  })

  it('maps known codes in French and falls back for others', () => {
    expect(errorText(fr, notFound)).toBe('Introuvable.')
    expect(errorText(fr, new ApiError(500, 'boom', 'Internal'))).toBe(fr.genericError)
    expect(errorText(fr, new Error('x'), fr.loadListingsError)).toBe(fr.loadListingsError)
  })
})
