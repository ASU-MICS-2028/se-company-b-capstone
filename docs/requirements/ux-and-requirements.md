# AutoCare: UX and Requirements

Nkenten Technologies · ICS 530 Software Engineering Essentials · Sprint 1, 22–23 November 2026

Alice Iris Kare Acquah and Elise Kennedy-Angbo · First draft for review

> Source: the Google Doc "AutoCare Sprint 1: UX and Requirements" (22–23 November 2026), copied here for #42 so the team can review it in the repo. Changed since that draft: Ama's car is now the demo car decided in #32 (2025 Toyota Corolla, petrol sedan, US-market, catalogue V03), and W1 is updated to match (#71). The low-fidelity wireframe images stay in the Google Doc; the current hi-fi screens are in [Figma](https://www.figma.com/design/JnVicS805fFgcOiNPTDPW6).

# Scope and assumptions

This first draft of the Sprint 1 UX and requirements is built from the Nkenten AutoCare proposal (14 November). It started with the MVP only: register a vehicle, log a service, see an explained reminder, search for a mechanic and view a profile, plus the admin review that makes "assessed" mean something. Payments, live dispatch, guaranteed arrival times and national coverage are out of scope, as in the proposal. The Figma designs have since added more screens. This document was updated to match them on 3 December 2026. For screens and wording, the Figma designs are correct. For behaviour, the decision log (D-001 to D-010) and the API contract are correct. Where they differ, raise it on GitHub.

Assumptions to confirm at the check-in:

* Kojo's main fears are being rejected for lacking a certificate and one unfair review damaging his name. The design answers both: skills are assessed in practice, and reviews are out of the MVP.

* The admin is a Nkenten staff member, not an outside assessor. A training-body partner stays a future option, as the proposal says.

* The driver and mechanic screens are built in Flutter, and staff use the React admin console in a desktop browser (D-009). Ama uses an Android phone with costly, patchy data, so the app needs to use little data and keep working when the signal drops.

* The personas are assumptions until we interview two drivers and one mechanic.

# Personas

Three people use the MVP: a driver who needs a mechanic and a record of her services, a mechanic who needs fair visibility, and an admin who keeps "assessed" honest.

|  | Ama, the driver | Kojo, the mechanic | Efua, the Nkenten admin |
| :---- | :---- | :---- | :---- |
| Who | 31, accountant, recently moved within Accra, owns a 2025 Toyota Corolla petrol sedan, US-market (catalogue V03) | 44, runs a roadside workshop, trained through a seven-year apprenticeship, no formal certificate | Nkenten team member who reviews listings and complaints part-time |
| Device and data | Android smartphone, buys data in small bundles, signal drops | Android smartphone, uses WhatsApp daily, rarely installs apps | Laptop and phone, reliable internet |
| Goals | Know when her Corolla is due for an oil change, tyre rotation, brake inspection or cabin air filter, and why. Find a nearby mechanic she can trust for a specific job. | Get new customers beyond referrals. Have a profile that shows what he can really do. | Approve only mechanics whose skills were checked. Resolve complaints quickly and fairly. |
| Frustrations | Paper receipts get lost. She has no idea which nearby workshops are good. | Platforms that demand certificates he never got. One angry customer spreading his name. | Unverified claims mixed with checked ones. No record of why a mechanic was approved. |
| Success looks like | She enters her last service once and sees each reminder as Up to date, Approaching or Overdue, with the reason. She contacts an assessed mechanic in under 2 minutes. | His profile shows "Assessed: brakes, servicing" and new customers call about those jobs. | Every approved mechanic has a dated assessment record she can point to. |
| In their words (assumed) | "I just need someone near me who won't cheat me." | "I have fixed cars for twenty years. Paper doesn't fix cars." | "If we say assessed, it has to mean something." |

*Ama and Kojo come from the proposal. Efua and every quote are assumptions until the interviews.*

# Core workflows

Three workflows cover the MVP, one per persona. Each names the screens it passes through.

## W1. Ama gets an explained service reminder

Register vehicle → Log service → Reminder view

1. Ama signs up, can turn on comfort settings (larger text, high contrast, read aloud, reduced motion, dark mode), and adds her car in four steps: make, model and year (2025 Toyota Corolla); where it was first sold, its engine and body, and the roads it mostly drives on (United States, petrol sedan, normal roads); the odometer reading, with help finding it; and an optional photo.

2. Her car is in the catalogue (V03), so the app links its maintenance rules: R01 engine oil and filter (10,000 mi / 16,093 km or 12 months), R03 tyre rotation and R04 brake inspection (5,000 mi or 6 months each), and R05 cabin air filter (30,000 mi or 36 months). If a driver says the car mostly drives on dirt or dusty roads, R02 replaces R01: oil and filter every 5,000 mi (8,047 km) or 6 months. A car that is not in the catalogue is stored as manual, and the driver is told reminders may be limited.

3. She logs her last service: what was done, the date, the odometer reading (optional) and whether the oil was the grade in her owner's manual. If it was not, or she is not sure, the normal oil interval is not used. She can add a short note, such as who did the work.

4. The reminder view shows each of her services as Up to date, Approaching or Overdue, with the time and distance threshold and the source of the rule.

5. Ama has no recorded tyre rotation, brake inspection or cabin filter service, so those cards (R03–R05) show **Unknown** and ask her to log the last service. A car without a verified schedule, such as a manual entry or the 2014 Corolla (V01), shows **Schedule unknown** for the vehicle, with a link to the owner's manual or mechanic guidance. If Ama's odometer reading is more than 30 days old, distance-based reminders show "Unknown until you update your odometer" and ask her to update it.

6. She can snooze a reminder that is not overdue, update her odometer, or mark a service as done. After the next service she logs it, and the reminder resets.

## W2. Ama finds and contacts a nearby assessed mechanic

Mechanic search → Mechanic profile

1. Ama picks a service, for example brake inspection, and types her neighbourhood or chooses to share her location.

2. The app shows the best match first, then other checked mechanics by distance, each with approximate distance and when availability was last reported. Mechanics who only self-report the service are grouped separately and marked not checked.

3. If nobody checked matches, she widens the area, up to 40 km. At 40 km, unchecked mechanics are shown, labelled, so she is not stuck.

4. She opens a profile: services, assessment details and date, location, availability update time and contact.

5. She calls or messages the mechanic outside the app. For a demo garage, a dialog says no call or message is sent (D-007). Offline, the app gives a USSD code to request help from any phone.

## W3. Efua assesses and lists Kojo

Admin screens and Kojo's profile

1. Efua adds Kojo's listing: garage, owner, phone, neighbourhood, range, services he says he offers and references. Every service starts as self-reported. Nkenten texts Kojo a link to set his password.

2. Efua checks identity and references and records the practical assessment per service, with assessor and date.

3. She sets each service to Assessed, Pending or Not assessed. Only assessed services make Kojo appear in matching searches.

4. Kojo, or Efua for him, updates his availability. The profile shows when it was last updated, and after 24 hours it shows as unknown. Kojo also sees job requests from drivers and from Nkenten, and accepts or declines each one.

5. If a complaint arrives, Efua records it, lets Kojo respond, and can suspend the listing. While it is suspended, Kojo cannot change his availability and drivers cannot find him.

# User stories

Fourteen stories cover the three workflows. Ten are Must for the 10 December demo. Each acceptance criterion is written so a tester can pass or fail it.

| ID | Story | Acceptance criteria | Screen | Priority |
| :---- | :---- | :---- | :---- | :---- |
| US-01 | As a driver, I want to create an account with my phone number or email, so that my records are kept. | Given valid details, when I sign up, then I am logged in and see an empty garage. Given an email already in use, then I see "An account with this email exists," and no second account is made. | Sign up | Must |
| US-02 | As a driver, I want to add my car's make, model, year, where it was first sold, engine and body, the roads it mostly drives on, odometer reading and an optional photo, so that reminders fit my car. | Given a model year in the catalogue, when I save, then the car is linked to its rules. Given a car not in the catalogue, when I save, then it is stored as manual and I am told reminders may be limited. Given a negative or blank odometer, then save is blocked with a message. | Register vehicle | Must |
| US-03 | As a driver, I want help finding my odometer reading, so that I enter it correctly. | Given the odometer field, when I tap "Where do I find this?", then a short explanation appears without leaving the form, and "Hide help" closes it (C3h, E6h). | Register vehicle | Must |
| US-04 | As a driver, I want to log a service with what was done, the date, the odometer reading, the oil grade and optional notes, so that I have a history. | Given a saved car, when I log a service, then it appears in the history, newest first. Given a mileage lower than the last logged one, then I am asked to confirm before saving. Given a future date, then save is blocked. The odometer reading and notes are optional. | Log service | Must |
| US-05 | As a driver, I want to see which services are up to date, approaching or overdue, so that I know what to do. | Given a service with an applicable rule and a logged history, when I open reminders, its calculated status appears in words as well as colour: **Up to date**, **Approaching** or **Overdue**. | Reminder view | Must |
| US-06 | As a driver, I want each reminder to explain its threshold and source, so that I can trust it. | Given a reminder, when I open it, then I see the time and distance threshold, my last service date and mileage, and the rule's named source. | Reminder view | Should |
| US-07 | As a driver, I want to know why a reminder is unavailable and what I can do about it. | Given a verified rule with no logged service, its card shows **Unknown** and asks me to log the last service. Given a car with no verified schedule, its reminder view shows **Schedule unknown** with a link to the owner's manual or mechanic guidance. | Reminder view | Must |
| US-08 | As a driver, I want to search for mechanics by service and neighbourhood, so that I find help near me. | Given a service and an area, when I search, then mechanics assessed for that service and serving that area appear first, best match first and then by distance, with approximate distance. Mechanics who only self-report the service appear in a separate group marked not checked. | Mechanic search | Must |
| US-09 | As a driver, I want to share my location only when I choose, so that my privacy is kept. | I can search by typing my neighbourhood without a location prompt. When I choose **Use my location**, the app explains why it needs my location. If permission is needed, my phone asks before the app accesses it. I can type a neighbourhood if I skip or decline. | Mechanic search | Should |
| US-10 | As a driver, I want to widen my search when nobody matches, so that I am not stuck. | Given no matches, when results load, then I see "No assessed mechanics here yet" and a button to widen the area, up to 40 km. | Mechanic search | Must |
| US-11 | As a driver, I want to see a mechanic's assessed services, assessment date, location, availability update time and contact, so that I choose with evidence. | Given a profile, when I open it, then assessed and self-reported skills are visibly separate, and availability shows "updated X hours ago", not a promised time. | Mechanic profile | Must |
| US-12 | As an admin, I want to record an assessment per service with assessor and date, so that "assessed" is traceable. | Given a mechanic, when I mark a service Assessed, then assessor name and date are required, and the change is logged. | Admin: review | Must |
| US-13 | As a mechanic, I want my availability shown with when it was last updated, so that drivers don't expect the impossible. | Given an availability change, when it is saved, then the profile shows the new status and its timestamp. | Mechanic profile | Should |
| US-14 | As an admin, I want to record a complaint, take the mechanic's response and suspend a listing if warranted, so that problems are handled fairly. | Given a complaint, when I record it, then the mechanic's response can be attached. Given a suspension, then the mechanic disappears from search at once. | Admin: complaints | Could |

# Functional requirements

Twelve functional requirements. Each traces to the stories that test it.

| ID | The system shall | Stories |
| :---- | :---- | :---- |
| FR-01 | Let users register and log in with email or phone and a password, with roles driver, mechanic and admin. | US-01 |
| FR-02 | Store vehicles with make, model, year, first-sold market, powertrain, body style, driving condition, odometer reading and an optional photo, and validate each field. | US-02, US-03 |
| FR-03 | Link a vehicle to catalogue maintenance rules when its model year is listed (selected Corolla, Camry, CR-V), and mark it manual otherwise. | US-02 |
| FR-04 | Store service records with service types, date, optional odometer reading, oil grade and optional notes, and list them newest first. | US-04 |
| FR-05 | Compare the current date and latest mileage with the rule's time and distance thresholds. Display the calculated status as **Up to date**, **Approaching** or **Overdue**. | US-05 |
| FR-06 | Show, for every reminder, the threshold applied, the last service used and the rule's source. | US-06 |
| FR-07 | For a verified rule with no logged service, show **Unknown** on the service card and prompt the driver to log the last service. For a vehicle with no verified schedule, show **Schedule unknown** once for the vehicle and link to the owner's manual or mechanic guidance. | US-07 |
| FR-08 | Filter mechanics by assessed service, assessment status, service area and availability, rank the best match first and then by approximate distance, and show self-reported mechanics separately, labelled as not checked. | US-08, US-10 |
| FR-09 | Accept a typed neighbourhood, and use device location only after an explicit user action. | US-09 |
| FR-10 | Show mechanic profiles that separate assessed services from self-reported claims, with assessment date and availability timestamp. | US-11, US-13 |
| FR-11 | Let admins record assessments per service with assessor and date, and log every status change. | US-12 |
| FR-12 | Let admins record complaints and mechanic responses, and suspend a listing so it leaves search results immediately. | US-14 |

# Non-functional requirements

Each has a target the test plan can measure. The numbers are first proposals for Germain and Isaac to confirm in the test plan.

| ID | Quality | Requirement | Proposed target |
| :---- | :---- | :---- | :---- |
| NFR-01 | Performance | Search and reminder requests respond quickly on the prototype server. | 95% of API responses under 500 ms with the demo data, under stated test conditions |
| NFR-02 | Light on data | Screens load on a slow connection and a small data bundle. | On first load of each of the five MVP driver screens with the staging demo data and an empty response cache, total API response body bytes must be under 100 KB (100,000 bytes). Record the release APK size separately. |
| NFR-03 | Usability | A new driver completes W1 without help. | At least 4 of 5 test users register a car and read a reminder unaided |
| NFR-04 | Accessibility | Screens are usable on small phones and by people with low vision. | Touch targets at least 44 px; text contrast at least 4.5:1; no status shown by colour alone |
| NFR-05 | Android and desktop | The driver app runs on Android phones. The admin console runs in current desktop browsers. | Verify the driver app on Android 10 at 360 dp. Test the admin console in current desktop Chrome at a viewport width of 1280 CSS px. |
| NFR-06 | Privacy | Only necessary personal data is collected; location only on user action; users can request deletion. Car photos and SMS go through the class's shared toolkit (`kit.mesorablocks.online`): photos are stored in a private AutoCare folder on Cloudflare R2 and served only to the car's owner; text messages are sent through Nalo, so the toolkit and Nalo receive the phone number of each driver or mechanic we text (a driver's request update, a mechanic's new request or sign-in code, a sign-up or password-reset code), and AutoCare never logs those numbers. A USSD caller has no account, so their number is kept on a request they send to a real mechanic only until the request is closed (accepted or declined), then 30 days, and then blanked. Job request updates (a mechanic's new request, a driver's accept or decline) also go by email through Resend to an account that has an email, besides the SMS; demo requests send nothing, and AutoCare never logs the addresses. Once a mechanic accepts a driver's request, the driver sees the phone number on the mechanic's account (D-017); My listing tells mechanics this before they accept. Sign-up and password-reset codes go by SMS, or by email through Resend when the account has no phone; only a keyed hash of each code is stored, and it expires after 10 minutes. Messages, car photos and engine recordings sent to the AutoCare assistant go to Anthropic (Claude) to get an answer: they are not stored or logged by AutoCare, the driver's name, email and location are not sent, and the app tells the driver before the first photo or recording is sent. In the admin console (D-016), only Owners see the Users page, and it shows as little as possible: name, role, date joined, numbers of cars and services, and contact details **masked** (`a***@example.com`, `+233 24 *** 4567`), with search by exact email or phone only. AutoCare stores each account's **last sign-in time** (the latest only: no history, IP address or device), shown only to Owners. The Usage page uses counts only, and any count about drivers from 1 to 4 shows as "fewer than 5" so no one can be picked out; weekly and per-model driver numbers never open a list of names. Push notifications go through Firebase Cloud Messaging: each phone's token is stored against its account and removed on sign-out, and the notification text never holds a driver's name or a phone number. The admin console's assistant usage keeps counts only (day, outcome, input kinds, topic, urgency, response time), with no user, text, media or location. The toolkit, Nalo, Cloudflare R2, Resend, Anthropic and Firebase count as data processors in the assessment against Ghana's Data Protection Act. | Assessed before launch against Ghana's Data Protection Act and DPC guidance; a driver can request deletion from Account and gets a confirmation (G4, G4d, G4x) |
| NFR-07 | Security | Accounts and roles are protected. | Store passwords only as salted, memory-hard scrypt hashes. Require a staff role on every admin endpoint (D-016: Owner, Reviewer, Viewer), checked on the server on every request, and HTTPS on every deployed service. Staff invite codes are single-use, expire after 7 days and are stored only as a hash. |
| NFR-08 | Explainability | Every reminder and every "assessed" label can be traced. | 100% of rules carry a source; 100% of assessments carry assessor and date |
| NFR-09 | Availability | Selected components stay up during the observation period. | Uptime / (uptime + downtime) over a stated period; target set in the test plan |
| NFR-10 | Maintainability | Any team member can build and test the code. | README build steps work on a fresh machine; core modules covered by unit tests |

# Added from the designs

The Figma designs include screens that the Sprint 1 stories did not cover. The stories and requirements below describe them so the test plan can cover them too. Each is marked in scope for the 10 December demo or after it (agreed in Sprint 5 planning, #131).

## New user stories

| ID | Story | Acceptance criteria | Screen | Priority |
| :---- | :---- | :---- | :---- | :---- |
| US-15 | As a driver, I want to snooze a reminder that is not overdue, so that it stops nagging me until I can act. | Given an approaching reminder, when I snooze it, then I can pick 1 week, 2 weeks or 30 days, and it returns on that date or as soon as it becomes overdue. Given an overdue reminder, then Snooze is disabled with a reason. A snooze can be undone. | E5, E5s, E5d, E5x | 10 Dec |
| US-16 | As a driver, I want to mark a reminder as done, so that I can record a service I already had. | Given a reminder, when I tap Mark as done, then the service is recorded and the reminder resets. | E1, E2 | 10 Dec |
| US-17 | As a driver, I want to update my odometer, so that distance-based reminders stay right. | Given a reading more than 30 days old, when I open reminders, then I see a prompt to update it and distance-based reminders show "Unknown until you update your odometer". A saved reading can be undone. | E3, E6, E1s | 10 Dec |
| US-18 | As a driver of a car with a maintenance minder, I want to report the code on my dashboard, so that the app follows it. | Given a supported car, when I report a code, then the matching reminder becomes due now. Given an unknown code, then it is noted and I am told to check my manual. | E7, E8 | After the demo |
| US-19 | As a driver, I want to keep more than one car and add a photo, so that I can tell my cars apart. | Given two cars, when I open my garage, then each shows its own status. Given no photo, then an illustration of a similar car is shown. | B4, C5, G7 | 10 Dec for several cars; photo after the demo |
| US-20 | As a driver, I want comfort settings, so that the app is easy for me to read and use. | Given a new account, when sign-up finishes, then I am offered larger text, high contrast, read aloud, reduced motion and dark mode, and can skip. Given Account, then I can change them at any time. | A5, A6, G4 | 10 Dec |
| US-21 | As a driver with patchy data, I want the app to keep working offline, so that I do not lose what I log. | Given no connection, when I log a service, then it is saved on my phone and syncs when I am back online. Given no connection, when I search for a mechanic, then I am told search needs internet and shown the USSD code. | G3, G8, G9 | After the demo |
| US-22 | As a driver without mobile data, I want to find a nearby mechanic assessed for the service I need using USSD. | With cellular signal and mobile data off, dial `*920*260#` and select **AutoCare (option 0)** (D-011). Choose a service and manually select a neighbourhood. Show nearby mechanics assessed for that service and let the driver open a result for details. If there are no matches, show a clear message. Label demo listings and tell the driver that no call or SMS is sent. The demo flow is tracked in #201 (#188). | U1 to U9 | Demo search (#201). SMS requests and replies (FR-17) are after the demo. |
| US-23 | As a mechanic, I want Nkenten to set up my account, so that I do not have to fill in a long form. | Given an admin has added my listing, when I enter the one-time code from the text message (or the code Nkenten gave me), then I set a password and land on My listing (D-015). | M0, H6 | After the demo |
| US-24 | As a mechanic, I want to see job requests from drivers and from Nkenten, so that I can take work. | Given new requests, when I open Requests, then each shows the job, area, distance and age, and admin jobs say "Assigned by Nkenten". The driver's number stays hidden until I accept. | M4, M4e, M7 | After the demo |
| US-25 | As a mechanic, I want to accept a request, so that the driver knows I am coming. | Given a request, when I accept, then the driver is told and I see their number and a Call button. | M5 | After the demo |
| US-26 | As a mechanic, I want to decline a request, so that it goes to someone else. | Given a request, when I decline, then I can give an optional reason, and the driver is never shown it. | M6 | After the demo |
| US-27 | As a mechanic, I want to know when my listing is paused, so that I understand why no jobs come. | Given a suspended listing, when I open My listing, then I see why and cannot change my availability. | M3 | After the demo |
| US-28 | As an admin, I want to add a mechanic's listing, so that mechanics who rarely install apps can still join. | Given the add form, when I save, then every service starts as self-reported, the listing is not in driver searches yet, and the admin sees a one-time sign-in code once. The system attempts to text it to the owner and tells the admin to share it directly if the text does not go out (D-015). | H6, H6s | After the demo |
| US-29 | As an admin, I want the admin site to be for staff only, so that drivers and mechanics cannot change listings. | Given a staff account, when I log in, then I see the listings. Given a driver or mechanic account, then I see that the page is for staff only. | H0, H0e, H00 | 10 Dec |
| US-30 | As a driver, I want demo garages to be clearly marked, so that I never try to reach a garage that does not exist. | Given a demo garage, when it appears anywhere, then it carries a DEMO label, and Contact opens a dialog that sends nothing (D-007). | F3, F5, F7, F8, F10, H1, M1 | 10 Dec |

## New functional requirements

| ID | The system shall | Stories | Scope |
| :---- | :---- | :---- | :---- |
| FR-13 | Let drivers snooze reminders that are not overdue for up to 30 days (D-005), and bring them back early if they become overdue. | US-15 | 10 Dec |
| FR-14 | Treat an odometer reading older than 30 days as out of date and stop computing distance-based status until it is updated. | US-17 | 10 Dec |
| FR-15 | Support maintenance-minder codes for cars that use them, and make the matching reminder due now. | US-18 | After the demo |
| FR-16 | Save drivers' records on the phone first and sync them when a connection returns (ADR-007). | US-21 | After the demo |
| FR-17 | Accept emergency requests by USSD and send them to checked mechanics. The mechanic is told by SMS and accepts or declines in the AutoCare Mechanic app (M4/M5), not by SMS reply. | US-22, US-24 | After the demo |
| FR-18 | Show mechanics job requests from drivers and admins, share the driver's number only after acceptance, and keep decline reasons from drivers. | US-24, US-25, US-26 | After the demo |
| FR-19 | Let admins create mechanic listings, show the admin a one-time sign-in code once, and attempt to text it to the mechanic. If the text does not go out, tell the admin to share the code directly (D-015). | US-23, US-28 | After the demo |
| FR-20 | Restrict the admin site to staff accounts. | US-29 | 10 Dec |
| FR-21 | Mark every demo record and never show a real phone number for one (D-007). | US-30 | 10 Dec |
| FR-22 | Store comfort settings per user and apply them on every screen. | US-20 | 10 Dec |

# Wireframes: the five MVP screens

Low-fidelity, at 360 px phone width. Grey fill marks the main action on each screen. Square brackets mark placeholder data; the real rules and demo mechanics come from Germain and Isaac's seed data.

## 1. Register vehicle

Shows. Make, model, year and powertrain pickers; odometer field with "Where do I find this?"; a note when the car is not in the catalogue; Save car. Stories. US-02, US-03

## 2. Log service

Shows. Car and last logged mileage at the top; date, mileage, service type and notes; a warning when mileage is lower than last time; history below, newest first. Stories. US-04

## 3. Reminder view

Each service row shows its status in words. Tap the row to see the rule, the last service and the source. If the last service is missing, the card shows **Unknown** and asks the driver to log it. If the car has no verified schedule, the view shows **Schedule unknown** with a link to the owner's manual or mechanic guidance. Stories. US-05, US-06, US-07

## 4. Mechanic search

Shows. Service picker, typed neighbourhood, and "Use my location" as a separate choice. Result cards show assessed services, distance and availability age. The empty state offers Widen area. Stories. US-08, US-09, US-10

## 5. Mechanic profile

Shows. Assessed services, each with date and assessor, kept apart from self-reported skills. Availability with its update time and a note that it is not a promised arrival. Call and WhatsApp. Stories. US-11, US-13

*Admin screens (staff log in, listings, assessment, add a mechanic, complaints) are designed in Figma as a desktop web app.*

# Next steps before Monday

* Alice: interview two drivers and one mechanic (three questions each) and update the personas and quotes.

* Elise: review the wireframes against the stories and mark anything missing or extra.

* Both: agree priorities at the check-in, then hand FR and NFR targets to Germain and Isaac for the test plan.
