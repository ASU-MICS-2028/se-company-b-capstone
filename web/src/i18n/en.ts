import type { AssessmentStatus, Verification } from '../domain/types'

// Every English string in the admin console. fr.ts must have exactly the same keys
// (TypeScript checks it), so a missing translation fails the build.
// Functions are for text with values in it; French uses the same arguments.

type Reported = 'available' | 'busy' | 'unavailable'
type ListingState = 'live' | 'suspended' | 'hidden'

export const en = {
  locale: 'en-GB',
  /** English shows the server's own error text; French maps codes instead. */
  serverMessages: true as boolean,

  // Language toggle
  languageLabel: 'Language',

  // Common
  genericError: 'Something went wrong. Please try again.',
  tryAgain: 'Try again',
  cancel: 'Cancel',
  none: 'none',
  errorCodes: {
    invalid_credentials: "That email and password don't match a staff account. Check both and try again.",
    unauthorized: 'Your session has ended. Log in again to continue.',
    forbidden: "You don't have access to this.",
    not_found: 'Not found.',
    future_date: "The assessment date can't be in the future.",
    validation_error: 'Some details are not valid. Check them and try again.',
    network_error: 'Cannot reach the AutoCare server. Check your connection and try again.',
  } as Record<string, string>,

  // Health line
  healthChecking: 'API: checking…',
  healthUnreachable: 'API: unreachable',
  healthLine: (status: string, db: string, version: string) => `API: ${status} · DB: ${db} · v${version}`,

  // Sidebar
  brandSub: 'Admin',
  navLabel: 'Admin',
  navListings: 'Listings',
  navComplaints: 'Complaints',
  navAssistant: 'Assistant usage',
  navComplaintsTitle: 'Complaints come after the demo (#126)',
  soon: 'Soon',
  signOut: 'Sign out',

  // Log in
  brandAlt: 'Nkenten AutoCare Admin',
  loginTitle: 'Staff log in',
  loginIntro: 'For the Nkenten team. Drivers and mechanics use the AutoCare app on their phone.',
  workEmail: 'Work email',
  password: 'Password',
  logIn: 'Log in',
  loggingIn: 'Logging in…',
  forgotPassword: 'Forgot your password? Ask another Nkenten admin to reset it.',
  wrongDetails: "That email and password don't match a staff account. Check both and try again.",
  noAccessTitle: 'This page is for Nkenten staff',
  noAccessBody: "This account doesn't have staff access. Log in with a staff account to continue.",
  logInAsStaff: 'Log in as staff',

  // Status words (same as the Flutter app's tags)
  assessmentLabels: {
    assessed: 'Assessed by Nkenten',
    pending: 'Assessment pending',
    self_reported: 'Self-reported, not checked',
    suspended: 'Suspended',
  } as Record<AssessmentStatus, string>,
  verificationLabels: {
    assessed: 'Assessed',
    pending: 'Pending',
    self_reported: 'Self-reported',
  } as Record<Verification, string>,
  listingLabels: {
    live: 'Live in search',
    suspended: 'Suspended',
    hidden: 'Not published',
  } as Record<ListingState, string>,
  availabilityWords: {
    available: 'Available',
    busy: 'Busy',
    unavailable: 'Unavailable',
  } as Record<Reported, string>,
  availabilityUnknown: 'Availability unknown',
  unknownLastReport: (ago: string) => `Availability unknown · last report ${ago}`,
  reported: (words: string, ago: string) => `${words} · reported ${ago}`,
  justNow: 'just now',
  minutesAgo: (n: number) => `${n} min ago`,
  hoursAgo: (n: number) => `${n} h ago`,
  daysAgo: (n: number) => `${n} days ago`,
  demoTag: 'DEMO',
  demoTitle: 'Fictional demo record',
  /** Service names by category. English uses the server's label, so this is empty. */
  categoryNames: {} as Record<string, string>,

  // Listings page
  listingsTitle: 'Mechanic listings',
  listingCount: (n: number) => (n === 1 ? '1 listing' : `${n} listings`),
  filterAria: 'Filter by assessment',
  filterLabels: {
    all: 'All',
    assessed: 'Assessed',
    pending: 'Pending',
    self_reported: 'Self-reported',
    suspended: 'Suspended',
  } as Record<AssessmentStatus | 'all', string>,
  loadingListings: 'Loading listings…',
  loadListingsError: 'Could not load listings.',
  noMatch: 'No listings match this filter.',
  colGarage: 'Garage',
  colArea: 'Area',
  colAssessment: 'Assessment',
  colAssessedOn: 'Assessed on',
  colAvailability: 'Availability',
  colInSearch: 'In search',
  colOpen: 'Open',
  suspendedNote: 'Suspended listings never appear to drivers.',
  pagerAria: 'Pages',
  previous: 'Previous',
  next: 'Next',
  pageOf: (page: number, count: number) => `Page ${page} of ${count}`,

  // Detail page
  loadingListing: 'Loading listing…',
  loadListingError: 'Could not load this listing.',
  listingNotFound: 'This listing does not exist.',
  backToListings: 'Back to listings',
  allListings: '← All listings',
  worksWithin: (km: string) => `works within ${km} km`,
  contactViaDemo: 'contact through the demo dialog',
  moreActions: 'More actions',
  suspendListingMenu: 'Suspend listing…',
  suspendedLead: 'Suspended.',
  suspendedTail: "Drivers can't find this listing or open its profile.",
  liftSuspension: 'Lift suspension',
  assessmentTitle: 'Assessment by service',
  assessmentHelp:
    'A service is only "Assessed" once someone has checked the work in person. Assessor and date are required.',
  noServices: 'This listing has no services yet.',
  saveAssessment: 'Save assessment',
  saving: 'Saving…',
  discardChanges: 'Discard changes',
  historyTitle: 'Change history',
  noHistory: 'No changes recorded yet.',
  actorDeleted: 'Deleted account',
  changeDetailsRemoved: 'Change details removed',
  actorSystem: 'System',
  actorYou: 'You',
  actorAdmin: (id: number) => `Admin #${id}`,
  driversSeeChange: 'Drivers see the change in search straight away.',
  savedOne: (service: string, status: string) => `Saved. ${service} is now ${status}.`,
  savedMany: 'Saved. The assessment is updated and search reflects it.',
  availabilityUpdated: 'Availability updated. Drivers see the new status now.',
  suspendedToast: (name: string) => `${name} is suspended and hidden from search.`,
  reinstatedToast: (name: string) => `${name} is back in search.`,
  liftTitle: (name: string) => `Lift the suspension on ${name}?`,
  lifting: 'Lifting…',
  liftBody: 'They appear in search again, and drivers can open their profile.',

  // Suspend dialog
  suspendTitle: (name: string) => `Suspend ${name}?`,
  suspendListing: 'Suspend listing',
  suspending: 'Suspending…',
  suspendBody:
    'They disappear from search at once, and their profile link stops working for drivers. You can lift the suspension later.',
  suspendReason: 'Reason (shown to the mechanic, not to drivers)',

  // Availability card
  availabilityTitle: 'Availability',
  availabilityHelp: 'Update it for the mechanic when they ask you to.',
  updating: 'Updating…',
  updateAvailability: 'Update availability',
  neverSet: 'Never set. Drivers see "Availability unknown".',
  lastSet: (date: string, time: string) => `Last set on ${date}, ${time}. Drivers see the time it was set.`,

  // Service card
  serviceAssessmentAria: (service: string) => `${service} assessment`,
  assessor: 'Assessor',
  date: 'Date',
  basis: 'Basis',
  basisPlaceholder: 'What was checked, e.g. diagnosed and fixed a charging fault on a test car',
  problemMissing: 'Assessor and date are required to mark a service Assessed.',
  problemFuture: "The assessment date can't be in the future.",

  // Assessment summaries and history
  summaryOther: (service: string, status: string) => `${service}: ${status}`,
  summaryAssessed: (service: string, who: string, date: string) => `${service}: Assessed by ${who}, ${date}`,
  saveTitleOne: (service: string, status: string) => `Mark ${service} as ${status}?`,
  saveTitleMany: (n: number) => `Save ${n} changes?`,
  /** "Battery and electrical assessed on" for services.<category>.<field>. */
  serviceField: (service: string, field: string) => `${service} ${field}`,
  historyStatus: (from: string, to: string) => `Status: ${from} → ${to}`,
  historyChange: (field: string, from: string, to: string) => `${field}: ${from} → ${to}`,
  shownAgain: 'Shown in search again',
  hiddenFromSearch: 'Hidden from search',
  suspendedWith: (reason: string) => `Suspended: ${reason}`,
  suspensionLifted: 'Suspension lifted',
  /** Field names in the change history; unknown fields show with underscores as spaces. */
  fieldNames: {} as Record<string, string>,

  // Assistant usage
  usageTitle: 'Assistant usage',
  usageIntro:
    'What kind of messages the AutoCare assistant gets. Counts only: no message, photo, recording, location or driver is stored for this.',
  usageRangeAria: 'Period',
  usageLastDays: (n: number) => `Last ${n} days`,
  usageLoading: 'Loading usage…',
  usageLoadError: 'Could not load assistant usage.',
  usageAnswered: 'Answered',
  usageErrors: 'Failed (assistant busy)',
  usageLimited: 'Over the daily limit',
  usageSearched: 'Searched for mechanics',
  usageNeedsLocation: 'Asked for a location',
  usageLatency: 'Average time to answer',
  usageSeconds: (s: string) => `${s} s`,
  usageByDay: 'By day',
  usageByInput: 'What drivers sent',
  usageByTopic: 'Topic',
  usageByUrgency: 'Urgency',
  usageDay: 'Day',
  usageCount: 'Messages',
  usageKind: 'Kind',
  usageInputs: { text: 'Text', photo: 'Photo', sound: 'Engine sound' } as Record<string, string>,
  usageTopics: {
    brakes: 'Brakes',
    engine: 'Engine',
    electrical: 'Electrical',
    tyres: 'Tyres',
    cooling: 'Cooling',
    other: 'Other',
  } as Record<string, string>,
  usageUrgencies: { none: 'No urgency', soon: 'See a mechanic soon', stop: 'Stop driving now' } as Record<
    string,
    string
  >,
}

export type Messages = typeof en
