# AutoCare: UX and Requirements

Nkenten Technologies · ICS 530 Software Engineering Essentials · Sprint 1, 22–23 November 2026

Alice Iris Kare Acquah and Elise Kennedy-Angbo · First draft for review

> Source: the Google Doc "AutoCare Sprint 1: UX and Requirements" (22–23 November 2026), copied here for #42 so the team can review it in the repo. Changed since that draft: Ama's car is now the demo car decided in #32 (2025 Toyota Corolla, petrol sedan, US-market, catalogue V03), and W1 is updated to match (#71). The low-fidelity wireframe images stay in the Google Doc; the current hi-fi screens are in [Figma](https://www.figma.com/design/JnVicS805fFgcOiNPTDPW6).

# Scope and assumptions

This first draft of the Sprint 1 UX and requirements is built from the Nkenten AutoCare proposal (14 November). It covers the MVP only: register a vehicle, log a service, see an explained reminder, search for a mechanic and view a profile, plus the admin review that makes "assessed" mean something. Payments, live dispatch, guaranteed arrival times and national coverage are out of scope, as in the proposal.

Assumptions to confirm at the check-in:

* Kojo's main fears are being rejected for lacking a certificate and one unfair review damaging his name. The design answers both: skills are assessed in practice, and reviews are out of the MVP.

* The admin is a Nkenten staff member, not an outside assessor. A training-body partner stays a future option, as the proposal says.

* Ama uses an Android smartphone with costly, patchy data, so screens must be light and work in a mobile browser.

* The personas are assumptions until we interview two drivers and one mechanic.

# Personas

Three people use the MVP: a driver who needs a mechanic and a record of her services, a mechanic who needs fair visibility, and an admin who keeps "assessed" honest.

|  | Ama, the driver | Kojo, the mechanic | Efua, the Nkenten admin |
| :---- | :---- | :---- | :---- |
| Who | 31, accountant, recently moved within Accra, owns a 2025 Toyota Corolla petrol sedan, US-market (catalogue V03) | 44, runs a roadside workshop, trained through a seven-year apprenticeship, no formal certificate | Nkenten team member who reviews listings and complaints part-time |
| Device and data | Android smartphone, buys data in small bundles, signal drops | Android smartphone, uses WhatsApp daily, rarely installs apps | Laptop and phone, reliable internet |
| Goals | Know when her Corolla is due for an oil change, tyre rotation, brake inspection or cabin air filter, and why. Find a nearby mechanic she can trust for a specific job. | Get new customers beyond referrals. Have a profile that shows what he can really do. | Approve only mechanics whose skills were checked. Resolve complaints quickly and fairly. |
| Frustrations | Paper receipts get lost. She has no idea which nearby workshops are good. | Platforms that demand certificates he never got. One angry customer spreading his name. | Unverified claims mixed with checked ones. No record of why a mechanic was approved. |
| Success looks like | She enters her last service once and sees each reminder as OK, Approaching or Overdue, with the reason. She contacts an assessed mechanic in under 2 minutes. | His profile shows "Assessed: brakes, servicing" and new customers call about those jobs. | Every approved mechanic has a dated assessment record she can point to. |
| In their words (assumed) | "I just need someone near me who won't cheat me." | "I have fixed cars for twenty years. Paper doesn't fix cars." | "If we say assessed, it has to mean something." |

*Ama and Kojo come from the proposal. Efua and every quote are assumptions until the interviews.*

# Core workflows

Three workflows cover the MVP, one per persona. Each names the screens it passes through.

## W1. Ama gets an explained service reminder

Register vehicle → Log service → Reminder view

1. Ama signs up and adds her car: 2025 Toyota Corolla, source market US, body style sedan, powertrain petrol, her driving condition (normal or dirt and dusty roads), whether her last oil met the recommended spec, and her current odometer reading. The form shows where to find the odometer reading.

2. Her car is in the catalogue (V03), so the app links its maintenance rules: R01 engine oil and filter, normal conditions (10,000 mi / 16,093 km or 12 months; only when her last oil met the spec), R02 engine oil and filter, dirt or dusty roads (5,000 mi / 8,047 km or 6 months), R03 tyre rotation and R04 brake inspection (5,000 mi or 6 months each), and R05 cabin air filter (30,000 mi or 36 months). A car that is not in the catalogue is stored as manual, and the driver is told reminders may be limited.

3. She logs her last service: date, mileage, service type and optional notes.

4. The reminder view shows each of her services as OK, Approaching or Overdue, with the time and distance threshold and the source of the rule.

5. Where a service has no logged history yet, for example the cabin air filter, the app says the schedule is unknown for that service and points her to the manual or a mechanic. It never guesses.

6. After the next service she logs it, and the reminder resets.

## W2. Ama finds and contacts a nearby assessed mechanic

Mechanic search → Mechanic profile

1. Ama picks a service, for example brake inspection, and types her neighbourhood or chooses to share her location.

2. The app shows mechanics assessed for that service in her area, nearest first, with approximate distance and when availability was last updated.

3. If nobody matches, she widens the area.

4. She opens a profile: services, assessment details and date, location, availability update time and contact.

5. She calls or messages the mechanic outside the app.

## W3. Efua assesses and lists Kojo

Admin screens and Kojo's profile

1. Kojo is registered with his identity, contact, workshop location, service area, services offered and references. In the prototype Efua enters this for him.

2. Efua checks identity and references and records the practical assessment per service, with assessor and date.

3. She sets each service to Assessed, Pending or Not assessed. Only assessed services make Kojo appear in matching searches.

4. Kojo, or Efua for him, updates his availability. The profile shows when it was last updated.

5. If a complaint arrives, Efua records it, lets Kojo respond, and can suspend the listing.

# User stories

Fourteen stories cover the three workflows. Ten are Must for the 10 December demo. Each acceptance criterion is written so a tester can pass or fail it.

| ID | Story | Acceptance criteria | Screen | Priority |
| :---- | :---- | :---- | :---- | :---- |
| US-01 | As a driver, I want to create an account with my phone number or email, so that my records are kept. | Given valid details, when I sign up, then I am logged in and see an empty garage. Given an email already in use, then I see "An account with this email exists," and no second account is made. | Sign up | Must |
| US-02 | As a driver, I want to add my car's make, model, year, powertrain and odometer reading, so that reminders fit my car. | Given a model year in the catalogue, when I save, then the car is linked to its rules. Given a car not in the catalogue, when I save, then it is stored as manual and I am told reminders may be limited. Given a negative or blank odometer, then save is blocked with a message. | Register vehicle | Must |
| US-03 | As a driver, I want help finding my odometer reading, so that I enter it correctly. | Given the odometer field, when I tap "Where do I find this?", then a short explanation appears without leaving the form. | Register vehicle | Must |
| US-04 | As a driver, I want to log a service with date, mileage, type and notes, so that I have a history. | Given a saved car, when I log a service, then it appears in the history, newest first. Given a mileage lower than the last logged one, then I am asked to confirm before saving. Given a future date, then save is blocked. | Log service | Must |
| US-05 | As a driver, I want to see which services are up to date, approaching or overdue, so that I know what to do. | Given a catalogue car with a logged service, when I open reminders, then each service shows one status, in words as well as colour. | Reminder view | Must |
| US-06 | As a driver, I want each reminder to explain its threshold and source, so that I can trust it. | Given a reminder, when I open it, then I see the time and distance threshold, my last service date and mileage, and the rule's named source. | Reminder view | Should |
| US-07 | As a driver, I want the app to say when it cannot tell my schedule, so that it never guesses. | Given a manual car or no logged service, when I open reminders, then I see "Schedule unknown" and a pointer to my manual or a mechanic, and no status is invented. | Reminder view | Must |
| US-08 | As a driver, I want to search for mechanics by service and neighbourhood, so that I find help near me. | Given a service and an area, when I search, then only mechanics assessed for that service and serving that area appear, nearest first, with approximate distance. | Mechanic search | Must |
| US-09 | As a driver, I want to share my location only when I choose, so that my privacy is kept. | Given I have not chosen to share, when I search, then the app uses the typed neighbourhood and never requests location. Given I tap "Use my location", then the browser asks permission first. | Mechanic search | Should |
| US-10 | As a driver, I want to widen my search when nobody matches, so that I am not stuck. | Given no matches, when results load, then I see "No assessed mechanics here yet" and a button to widen the area. | Mechanic search | Must |
| US-11 | As a driver, I want to see a mechanic's assessed services, assessment date, location, availability update time and contact, so that I choose with evidence. | Given a profile, when I open it, then assessed and self-reported skills are visibly separate, and availability shows "updated X hours ago", not a promised time. | Mechanic profile | Must |
| US-12 | As an admin, I want to record an assessment per service with assessor and date, so that "assessed" is traceable. | Given a mechanic, when I mark a service Assessed, then assessor name and date are required, and the change is logged. | Admin: review | Must |
| US-13 | As a mechanic, I want my availability shown with when it was last updated, so that drivers don't expect the impossible. | Given an availability change, when it is saved, then the profile shows the new status and its timestamp. | Mechanic profile | Should |
| US-14 | As an admin, I want to record a complaint, take the mechanic's response and suspend a listing if warranted, so that problems are handled fairly. | Given a complaint, when I record it, then the mechanic's response can be attached. Given a suspension, then the mechanic disappears from search at once. | Admin: complaints | Could |

# Functional requirements

Twelve functional requirements. Each traces to the stories that test it.

| ID | The system shall | Stories |
| :---- | :---- | :---- |
| FR-01 | Let users register and log in with email or phone and a password, with roles driver, mechanic and admin. | US-01 |
| FR-02 | Store vehicles with make, model, year, powertrain and odometer reading, and validate each field. | US-02, US-03 |
| FR-03 | Link a vehicle to catalogue maintenance rules when its model year is listed (selected Corolla, Camry, CR-V), and mark it manual otherwise. | US-02 |
| FR-04 | Store service records with date, mileage, service type and optional notes, and list them newest first. | US-04 |
| FR-05 | Compute each service's status (up to date, approaching, overdue) by comparing the current date and latest mileage with the rule's time and distance thresholds. | US-05 |
| FR-06 | Show, for every reminder, the threshold applied, the last service used and the rule's source. | US-06 |
| FR-07 | Report "schedule unknown" when a rule or service history is missing, and never infer a status. | US-07 |
| FR-08 | Filter mechanics by assessed service, assessment status, service area and availability, and rank results by approximate distance. | US-08, US-10 |
| FR-09 | Accept a typed neighbourhood, and use device location only after an explicit user action. | US-09 |
| FR-10 | Show mechanic profiles that separate assessed services from self-reported claims, with assessment date and availability timestamp. | US-11, US-13 |
| FR-11 | Let admins record assessments per service with assessor and date, and log every status change. | US-12 |
| FR-12 | Let admins record complaints and mechanic responses, and suspend a listing so it leaves search results immediately. | US-14 |

# Non-functional requirements

Each has a target the test plan can measure. The numbers are first proposals for Germain and Isaac to confirm in the test plan.

| ID | Quality | Requirement | Proposed target |
| :---- | :---- | :---- | :---- |
| NFR-01 | Performance | Search and reminder requests respond quickly on the prototype server. | 95% of API responses under 500 ms with the demo data, under stated test conditions |
| NFR-02 | Light on data | Pages load on a slow connection and a small data bundle. | Each MVP screen under 500 KB on first load |
| NFR-03 | Usability | A new driver completes W1 without help. | At least 4 of 5 test users register a car and read a reminder unaided |
| NFR-04 | Accessibility | Screens are usable on small phones and by people with low vision. | Touch targets at least 44 px; text contrast at least 4.5:1; no status shown by colour alone |
| NFR-05 | Mobile | The app works in mobile browsers without an install. | Works in current Chrome for Android at 360 px width |
| NFR-06 | Privacy | Only necessary personal data is collected; location only on user action; users can request deletion. | Assessed before launch against Ghana's Data Protection Act and DPC guidance |
| NFR-07 | Security | Accounts and roles are protected. | Passwords hashed (bcrypt or argon2); role-based access on every admin endpoint; HTTPS on any deployed service |
| NFR-08 | Explainability | Every reminder and every "assessed" label can be traced. | 100% of rules carry a source; 100% of assessments carry assessor and date |
| NFR-09 | Availability | Selected components stay up during the observation period. | Uptime / (uptime + downtime) over a stated period; target set in the test plan |
| NFR-10 | Maintainability | Any team member can build and test the code. | README build steps work on a fresh machine; core modules covered by unit tests |

# Wireframes: the five MVP screens

Low-fidelity, at 360 px phone width. Grey fill marks the main action on each screen. Square brackets mark placeholder data; the real rules and demo mechanics come from Germain and Isaac's seed data.

## 1. Register vehicle

Shows. Make, model, year and powertrain pickers; odometer field with "Where do I find this?"; a note when the car is not in the catalogue; Save car. Stories. US-02, US-03

## 2. Log service

Shows. Car and last logged mileage at the top; date, mileage, service type and notes; a warning when mileage is lower than last time; history below, newest first. Stories. US-04

## 3. Reminder view

Shows. One row per service with its status in words. Tapping a row expands the rule, the last service and the named source. "Schedule unknown" points to the manual or a mechanic. Stories. US-05, US-06, US-07

## 4. Mechanic search

Shows. Service picker, typed neighbourhood, and "Use my location" as a separate choice. Result cards show assessed services, distance and availability age. The empty state offers Widen area. Stories. US-08, US-09, US-10

## 5. Mechanic profile

Shows. Assessed services, each with date and assessor, kept apart from self-reported skills. Availability with its update time and a note that it is not a promised arrival. Call and WhatsApp. Stories. US-11, US-13

*Admin screens (review and complaints) are not among the five MVP wireframes. A simple table view is enough for the prototype.*

# Next steps before Monday

* Alice: interview two drivers and one mechanic (three questions each) and update the personas and quotes.

* Elise: review the wireframes against the stories and mark anything missing or extra.

* Both: agree priorities at the check-in, then hand FR and NFR targets to Germain and Isaac for the test plan.
