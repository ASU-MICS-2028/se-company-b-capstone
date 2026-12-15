import { describe, expect, it } from 'vitest'
import { canCreate, draftErrors, EMPTY_DRAFT, ghanaPhone, showPhone, toInput, type NewMechanicDraft } from './newMechanic'

const filled: NewMechanicDraft = {
  name: ' Tema Motorway Garage ',
  ownerName: 'Kwesi Boateng',
  ownerPhone: '024 123 4567',
  neighbourhood: 'Osu',
  radiusKm: '15',
  services: ['oil_service', 'brake_service'],
  references: '  ',
}

describe('ghanaPhone (D-003, D-004)', () => {
  it.each(['024 123 4567', '24 123 4567', '+233 24 123 4567', '+233 024 123 4567', '00233241234567'])(
    '%s becomes +233241234567',
    (input) => expect(ghanaPhone(input)).toBe('+233241234567'),
  )

  it.each(['12345', '024 123 456', 'abc', '+44 7700 900123'])('%s is refused', (input) =>
    expect(ghanaPhone(input)).toBeNull(),
  )
})

it('Create stays disabled until everything required is filled and valid', () => {
  expect(canCreate(EMPTY_DRAFT)).toBe(false)
  expect(canCreate(filled)).toBe(true)
  expect(canCreate({ ...filled, services: [] })).toBe(false)
  expect(canCreate({ ...filled, ownerPhone: '12345' })).toBe(false)
  expect(canCreate({ ...filled, radiusKm: '0' })).toBe(false)
  expect(canCreate({ ...filled, radiusKm: '51' })).toBe(false)
})

it('only shows messages for fields that are filled in but wrong', () => {
  expect(draftErrors(EMPTY_DRAFT)).toEqual({})
  expect(draftErrors({ ...filled, ownerPhone: '123', radiusKm: '99' })).toEqual({
    ownerPhone: 'Enter a Ghana mobile number, e.g. 024 123 4567.',
    radiusKm: 'Enter a distance from 1 to 50 km.',
  })
})

it('builds the proposed request', () => {
  expect(toInput(filled)).toEqual({
    name: 'Tema Motorway Garage',
    owner_name: 'Kwesi Boateng',
    owner_phone: '+233241234567',
    neighbourhood: 'Osu',
    service_radius_km: 15,
    services: ['oil_service', 'brake_service'],
    references: null,
  })
})

describe('showPhone', () => {
  it('spaces a Ghana number for reading aloud', () => expect(showPhone('+233241234567')).toBe('+233 24 123 4567'))
  it('leaves anything else as it is', () => expect(showPhone('+15550100')).toBe('+15550100'))
})
