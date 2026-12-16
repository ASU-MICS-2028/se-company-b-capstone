# UX: screens and workflows

These images are exported from the [Nkenten AutoCare Figma file](https://www.figma.com/design/JnVicS805fFgcOiNPTDPW6) (pages "v2 · Driver app" and "v2 · Mechanic & admin"), exported on 15 December 2026 for #42 (which absorbed #74). Figma is still the source of truth for screens and wording. If a screen changes there, export it again. The workflows below follow W1 to W3 in the [UX and requirements document](../requirements/ux-and-requirements.md#core-workflows). Each step names the Figma frames it passes through.

## Driver app (Android, Flutter)

| Section | Frames | Stories |
|---|---|---|
| [A · Log in and sign up](a-log-in-and-sign-up.png) | A0–A7 | US-01, US-20 |
| [B · Garage](b-garage.png) | B1–B6 | US-02, US-19 |
| [C · Add a car](c-add-a-car.png) | C1–C7 | US-02, US-03 |
| [D · Log a service](d-log-a-service.png) | D1–D6 | US-04 |
| [E · Reminders](e-reminders.png) | E1–E8 | US-05 to US-07, US-15 to US-18 |
| [F · Find a mechanic](f-find-a-mechanic.png) | F1–F10 | US-08 to US-11, US-13, US-30 |
| [G · States and account](g-states-and-account.png) | G1–G9, dark mode | US-20 to US-22 |

![A · Log in and sign up](a-log-in-and-sign-up.png)
![B · Garage](b-garage.png)
![C · Add a car](c-add-a-car.png)
![D · Log a service](d-log-a-service.png)
![E · Reminders](e-reminders.png)
![F · Find a mechanic](f-find-a-mechanic.png)
![G · States and account](g-states-and-account.png)

## Mechanic app and admin console

| Section | Frames | Stories |
|---|---|---|
| [M · Mechanic app](m-mechanic-app.png) | M0–M7, M1u | US-13, US-23 to US-27 (after the demo) |
| [H · Admin console (desktop web)](h-admin-console.png) | H0–H6 | US-12, US-14, US-28, US-29 |

![M · Mechanic app](m-mechanic-app.png)
![H · Admin console](h-admin-console.png)

## Workflow diagrams

### W1. Ama gets an explained service reminder

```mermaid
flowchart TD
    A[Sign up<br/>A3 → A7] --> A6[Comfort settings, optional<br/>A6]
    A6 --> C1[Add a car: make, model, year<br/>C1]
    C1 --> C2[Where it was first sold, engine and body,<br/>roads it mostly drives on<br/>C2]
    C2 --> C3[Odometer, with help<br/>C3, C3h]
    C3 --> C5[Photo, optional<br/>C5]
    C5 --> Q{Catalogue car with verified rules<br/>and handbook confirmed?}
    Q -- Yes --> C6[Reminders supported<br/>C6]
    Q -- No --> C7[Reminders limited<br/>C7]
    C6 --> D[Log last service: what, when, odometer,<br/>oil met the manual's grade?<br/>D1 → D4]
    C7 --> D
    D --> D6[Service logged<br/>D6]
    D6 --> E1[Reminders: Up to date, Approaching, Overdue<br/>with threshold and source<br/>E1, E2, E2w]
    E1 --> S{Odometer more than<br/>30 days old?}
    S -- Yes --> E3[Unknown until you update<br/>your odometer<br/>E3 → E6]
    E3 --> E1
    S -- No --> ACT[Snooze if not overdue E5,<br/>update odometer E6,<br/>or mark as done]
    E1 -. no verified schedule .-> E4[Schedule unknown:<br/>see the manual or a mechanic<br/>E4]
```

### W2. Ama finds and contacts a nearby assessed mechanic

```mermaid
flowchart TD
    F1[Pick a service and type a neighbourhood<br/>F1] --> LOC{Use my location?}
    LOC -- Yes --> F2[Asks before using location<br/>F2]
    LOC -- No --> NB{Known neighbourhood?}
    NB -- No --> F6[Suggestions<br/>F6] --> F1
    NB -- Yes --> R
    F2 --> R{Checked mechanic within radius?}
    R -- Yes --> F3[Best match, other options,<br/>not-checked list kept apart<br/>F3]
    R -- "No, below 40 km" --> F4[Widen to 20 or 40 km<br/>F4] --> R
    R -- "No, at 40 km" --> F5[Unchecked mechanics shown, labelled<br/>F5]
    F3 --> F7[Profile: checked skills, assessment date,<br/>availability age<br/>F7, F10]
    F5 --> F7
    F7 --> DEMO{Demo garage?}
    DEMO -- Yes --> F8[Demo dialog: nothing is sent<br/>F8, D-007]
    DEMO -- No --> CALL[Call or message outside the app]
    F7 -. listing hidden .-> F9[This listing isn't available<br/>F9]
    F1 -. offline .-> G9[USSD code for help<br/>G9, after the demo]
```

### W3. Efua assesses and lists Kojo

```mermaid
flowchart TD
    H0[Staff log in<br/>H0] --> H6[Add Kojo's listing,<br/>every service self-reported<br/>H6, H6s]
    H6 --> SMS[Nkenten texts Kojo a sign-in code;<br/>he sets his password<br/>M0]
    H6 --> H2[Check identity and references,<br/>record the assessment per service<br/>H2]
    H2 --> SET{Each service: Assessed,<br/>Pending or Self-reported}
    SET --> H2s[Assessment saved<br/>H2s]
    H2s --> MATCH[Only assessed services appear<br/>in driver searches]
    SMS --> M1[Kojo updates availability<br/>M1, M2]
    M1 --> REQ[Kojo sees requests,<br/>accepts or declines<br/>M4 → M7]
    H0 --> H3[Complaint arrives:<br/>record it<br/>H3, H3c]
    H3 --> H4{Suspend the listing?<br/>H4}
    H4 -- Yes --> H1s[Suspended: hidden from drivers,<br/>Kojo can't change availability<br/>H1s, M3]
```
