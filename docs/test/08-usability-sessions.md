# Usability sessions: script and observation sheet

Formative usability test from the [test plan](03-test-plan-outline.md) ("System, usability, and performance"), tracked in #147. It measures **NFR-03**: at least 4 of 5 test users register a car and read a reminder unaided.

- **Who:** 5 to 8 drivers, ideally Accra drivers like Ama (persona), recruited through classmates, family and contacts.
- **When:** Sprint 8 (12–14 Dec), on the release APK (the same build as the demo).
- **Owners:** Isaac runs the test plan and reports the results. Alice owns this script and the observation sheet.
- **Length:** about 25 minutes per person: 5 for the introduction and consent, about 15 for the tasks and 5 for the wrap-up.

Items marked **(to agree)** are proposals for the team.

## Before the sessions

- [ ] **Book participants by 8 Dec.** Record only a participant code (P1, P2, …) and how they were recruited. Names stay off GitHub.
- [ ] **Prepare test accounts (D-008).** One per participant, created in advance on staging, with made-up names, emails and phone numbers. Participants never type their own details. Keep the list of logins off GitHub.
- [ ] **Reset staging data** so each account starts with an empty garage, and the demo mechanics (DEMO records) are loaded.
- [ ] **Prepare the test phone:** the release APK installed and signed out, a charged battery, mobile data or Wi-Fi, and notifications muted. Turn location **off**, because participants type a neighbourhood (see the note under Task 4).
- [ ] **Print the materials:** consent forms, task cards (one task per card) and one observation sheet per participant.
- [ ] **Run a pilot** with a teammate to check the timings and the wording.
- [ ] **Assign roles:** one moderator, who reads the script and stays neutral, and one note-taker, who fills in the observation sheet and keeps time. **(to agree:** who takes which role in each session)

## Consent (read aloud, then sign)

> Thank you for helping. We are students testing an app for car reminders and finding mechanics, and we are testing **the app, not you**. There are no wrong answers. If something is confusing, that's what we need to know.
>
> You will use a test account we made, so none of your own details go into the app. We will take written notes and time each task. We won't record your face or voice. **(to agree:** whether to screen-record the test phone; if so, ask separately)
>
> Your results are anonymous. You'll be "P1", "P2" and so on, and nothing we publish will name you. You can stop at any time, without giving a reason.

Consent form, one per participant, kept on paper and not on GitHub:

| | |
|---|---|
| Participant code | P__ |
| I understand what the session involves and that I can stop at any time. | ☐ Yes |
| I agree to written notes and timings being used, anonymously, in a university project report. | ☐ Yes |
| Screen recording of the test phone (only if agreed). | ☐ Yes ☐ No |
| Signature and date | |

## Warm-up questions (about 2 minutes)

1. Do you drive a car regularly? What kind?
2. How do you usually know when your car needs a service?
3. How did you find a mechanic the last time you needed one?

## Moderator rules

- Read each task card as written. Don't name buttons or screens.
- If they ask how, reply "What would you try?" If they're stuck for **2 minutes** **(to agree)**, or ask to move on, mark the task as **Helped** or **Failed** and give the smallest hint needed.
- Ask them to think aloud. Write down quotes word for word.
- Start the timer when they finish reading the card. Stop it when they say they're done or reach the success state.

## Tasks

Hand over one card at a time. The details on each card are made up and match the demo data.

### Task 0: Sign in (not scored)

> *"Sign in with the account on this card."* (prepared test login)

- **Watch for:** on Welcome, did they hesitate over **Get started**, or try to slide it, before finding **Log in**? Note it on the sheet. It tells us whether the plain button (#189) cleared up the confusion the old slider-shaped pill caused.

### Task 1: Register a car (NFR-03)

> *"You drive a 2025 Toyota Corolla. It's a petrol saloon car that was first sold in the USA. You drive it normally, mostly on paved roads. You've checked these details against your owner's manual. It has 48,000 km on the clock. Add it to the app."*

- **Success:** the car is in the garage with the right make, model, year, market, body style and odometer, the box confirming the details match the owner's manual is ticked, and it was added without help. Without that tick, the car shows "Reminders limited" and Task 3 can't succeed (#134, #136).
- **Watch for:** confusion over "market", "body style" or the owner's manual check; going back to fix an entry; any error messages.

### Task 2: Log a service

> *"Your last oil and filter change was on 1 June 2026, at 40,000 km. The oil you used met the specification in your handbook. Record it."*

- **Success:** the service is saved against the Corolla with the right date and odometer, and they answered that the oil met the manual's recommendation. The oil question is asked when logging an oil service, not at registration (W1, M-04). Without that answer, R01 reads "Unknown" in Task 3.
- **Watch for:** the date picker; km or miles; finding where to log a service; the oil question.

### Task 3: Read a reminder and say why it's due (NFR-03)

> *"Look at your oil reminder. Tell me in your own words whether you need to do anything, and when the next oil change is due."*

- **Success:** they say the oil is **up to date** and next due **around 1 June 2027 or 56,093 km**, whichever comes first, and they can point to the reason or source. A matching paraphrase counts as success.
- **Also note:** what they think "Unknown" means on the other reminders (R03–R05). Their rules now ship (#170), but no service is logged for them, so they show "Unknown" with a prompt to log the last service. This feeds #143's two kinds of unknown.

### Task 4: Find an assessed mechanic (median time to a suitable mechanic)

> *"Your brakes are squeaking. You're in Osu. Find a mechanic whose brake work Nkenten has checked, look at their details, and try to contact them."*

- **Success:** they open the profile of a mechanic **assessed for brakes**, not one from the "not checked" list, and reach the contact step. The demo contact dialog (D-007) is the expected end point, since nothing is really sent.
- **Time:** from reading the card to opening a suitable profile. This gives the **median time to a suitable mechanic**.
- **Watch for:** whether they can tell **Assessed** from **Self-reported** without help (NFR-04), and whether they understand the DEMO label.
- **Note:** participants type "Osu" rather than using "Use my location". Their real position is never sent to staging. The location option is checked in testing, not in these sessions.

## Wrap-up questions (about 3 minutes)

1. What was the hardest part?
2. Would you trust a mechanic marked "Assessed by Nkenten" more than another one? Why?
3. Anything you expected the app to do that it didn't?
4. On a scale of 1 (very hard) to 5 (very easy), how easy was the app to use overall?

## Observation sheet (one per participant)

Participant **P__** · Date ____ · Build ID ____ · Phone ____ · Moderator ____ · Note-taker ____

| Task | Result (Unaided / Helped / Failed) | Time (m:ss) | Errors (count) | Hints given | Notes and quotes |
|---|---|---|---|---|---|
| 1 Register a car | | | | | |
| 2 Log a service | | | | | |
| 3 Read a reminder | | | | | |
| 4 Find an assessed mechanic | | | | | |

An **error** is any wrong path the participant has to back out of: a wrong screen, a wrong value they correct, or an error message. A **hint** is anything the moderator says beyond reading the card.

Welcome (Task 0): hesitated or tried to slide Get started? Yes / No ____

Wrap-up: hardest part ____ · trust in "Assessed" ____ · expectations not met ____ · ease (1–5) ____

## Results summary (for Isaac's report)

| Measure | Result |
|---|---|
| Sample size and recruitment | n = __, recruited via __ |
| Task 1 completed unaided | __ of __ |
| Task 3 completed unaided | __ of __ |
| **NFR-03** (at least 4 of 5 register a car and read a reminder unaided) | Met / Not met |
| Task 4: median time to a suitable mechanic | __ m __ s |
| Errors per task (median) | T1 __ · T2 __ · T3 __ · T4 __ |
| Ease rating (median, 1–5) | __ |
| Limits | e.g. small sample, recruited from contacts, one phone model, demo data |

Turn each finding into a GitHub issue that links #147. Note how many participants it affected.
