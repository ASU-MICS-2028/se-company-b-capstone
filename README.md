<p align="center">
  <img src="mobile/assets/images/logo_mark_colour.svg" alt="Nkenten AutoCare logo" width="120">
</p>

<h1 align="center">Nkenten AutoCare</h1>

<p align="center">
  Explained service reminders, a service history, and nearby mechanics whose skills were checked in person, for car owners in Accra.<br>
  Nkenten Technologies · ICS 530 Software Engineering Essentials · Ashesi University · December 2026
</p>

<p align="center">
  <a href="https://github.com/ASU-MICS-2028/se-company-b-capstone/tree/v0.3.3"><img alt="Version v0.3.3" src="https://img.shields.io/badge/version-v0.3.3-1e5f66?style=flat-square"></a>
  <img alt="ASERC 18 Dec 2026" src="https://img.shields.io/badge/ASERC-18_Dec_2026-1e5f66?style=flat-square">
  <img alt="FastAPI" src="https://img.shields.io/badge/API-FastAPI-22313f?style=flat-square">
  <img alt="Flutter" src="https://img.shields.io/badge/apps-Flutter-22313f?style=flat-square">
  <img alt="React + TypeScript + Vite" src="https://img.shields.io/badge/admin-React_%2B_TS_%2B_Vite-22313f?style=flat-square">
  <img alt="SQLite" src="https://img.shields.io/badge/db-SQLite-22313f?style=flat-square">
</p>

<p align="center">
  <a href="https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-backend.yml"><img alt="Backend CI" src="https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-backend.yml/badge.svg?branch=dev"></a>
  <a href="https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-web.yml"><img alt="Web CI" src="https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-web.yml/badge.svg?branch=dev"></a>
  <a href="https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-mobile.yml"><img alt="Mobile CI" src="https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-mobile.yml/badge.svg?branch=dev"></a>
</p>

<p align="center">
  <a href="#try-it">Try it</a> ·
  <a href="#how-the-pieces-fit-together">How it fits together</a> ·
  <a href="#results">Results</a> ·
  <a href="#the-team">The team</a> ·
  <a href="#run-it-locally">Run it locally</a>
</p>

---

## The problem

Ama drives a Toyota Corolla in Accra. She doesn't know when it is due for an oil change or a brake check, and her service receipts get lost. When something goes wrong, she has no way to tell which nearby workshop she can trust.

Kojo is a mechanic. He trained through a seven-year apprenticeship and has no certificate, so platforms that ask for paper shut him out, and his work only reaches people through referrals.

AutoCare connects the two. Ama gets reminders that say *why* a service is due, and she finds mechanics near her whose skills a Nkenten admin has **assessed in practice**, with the date and the assessor on record. A driver with no data can still reach a mechanic by dialling the class's shared USSD code.

**Status:** [v0.3.3](https://github.com/ASU-MICS-2028/se-company-b-capstone/tree/v0.3.3) is on production for the Ashesi Software Engineering Research Conference (ASERC) on 18 Dec 2026. The personas, workflows and requirements are in [docs/requirements/ux-and-requirements.md](docs/requirements/ux-and-requirements.md).

## How it works

1. **Add a car.** Make, model and year, where it was first sold, its engine, the roads it mostly drives on, and the odometer reading. Cars in the catalogue get sourced maintenance rules; other cars can be entered by hand.
2. **Log services.** What was done, when, and the mileage. The app asks for confirmation when a reading goes backwards or jumps.
3. **See explained reminders.** Each service shows **Up to date**, **Approaching**, **Overdue** or **Unknown**, with the time and distance threshold and the source of the rule ([rule spec](docs/rules/01-reminder-rule-spec.md)).
4. **Find a mechanic.** Search by service, and by neighbourhood or current location. Assessed mechanics come first, with the date and assessor of each skill ([matching spec](docs/rules/02-mechanic-matching-spec.md)).
5. **Request the service.** The mechanic gets the request by SMS, email and push notification, and accepts or declines in the mechanic app. The driver is told the same way. Neither side sees the other's phone number until the mechanic accepts.
6. **Ask Fita, the assistant.** Describe a problem, send a photo or a short engine recording, and get general advice and an urgency level. It is not a diagnosis: every answer says "This isn't a mechanic's inspection."

Without data, a driver dials **`*920*260#`**, chooses **0. AutoCare**, picks a service and an area, and chooses a mechanic, who gets the request by SMS.

## At a glance

| | |
|---|---|
| **Product** | Driver app (Flutter, Android and iOS), mechanic app (Flutter), admin console (React), USSD menu, one API |
| **Users we designed for** | A driver on an Android phone with costly, patchy data; a mechanic with no formal certificate; a Nkenten admin who assesses mechanics ([personas](docs/requirements/ux-and-requirements.md#personas)) |
| **Architecture** | Modular monolith: one FastAPI app and one SQLite database behind repositories, with the reminder and matching rules in pure Python cores ([ADR-001](docs/adr/001-modular-monolith.md), [ADR-002](docs/adr/002-layered-modules.md), [ADR-003](docs/adr/003-sqlite-behind-repositories.md)) |
| **Rules** | Sourced reminder rules for the Toyota Corolla, Toyota Camry and Honda CR-V; mechanic filters, ranking and fallbacks |
| **Availability (NFR-09)** | Over 72 hours on staging, 10 to 13 Dec: health 99.93%, reminders 99.72%, search 99.54%, against a target of 99.0%. No outage lasted longer than one minute ([results](docs/test/09-availability-results.md)) |
| **Response time (NFR-01)** | 99.8% of 922 server-side responses under 500 ms (target 95%); reminders and search p95 110 ms ([results](docs/test/10-performance-results.md)) |
| **Tests at v0.3.3** | Backend 459 and admin console 145 (green CI runs on the v0.3.3 commit); driver app 292 and mechanic app 64 (green runs at v0.3.2; the apps are unchanged in v0.3.3). Every pull request runs them |
| **Languages** | English and French in the apps and the admin console ([ADR-008](docs/adr/008-english-and-french.md)) |

## Try it

| What | Where |
|---|---|
| Driver and mechanic apps (Android) | [v0.3.2 release](https://github.com/ASU-MICS-2028/se-company-b-capstone/releases/tag/v0.3.2): `autocare-driver-v0.3.2.apk` and `autocare-mechanic-v0.3.2.apk`. v0.3.3 changed only the admin console, so these are the current apps |
| Admin console | <https://autocare-prod.mesorablocks.online>. Admin accounts are created by the team on request |
| USSD | Dial `*920*260#` and choose `0` |
| Staging (the `staging` branch) | <https://autocare.mesorablocks.online> |

Drivers sign up in the app with a phone number or email and confirm it with a one-time code. Mechanics can't sign up: an admin adds the listing, and the owner gets an invite code by SMS. Mechanics whose names start with "DEMO -" are made-up records for the demo; requests to them never send a text, email or notification ([D-007](docs/requirements/decisions.md)).

## How the pieces fit together

<p align="center">
  <img src="docs/architecture/system-architecture.svg" width="860" alt="Nkenten AutoCare system architecture from Sprint 2: the driver app and the admin console call one FastAPI API, which stores data in SQLite. Coolify builds and runs the stack on a VPS.">
</p>

<p align="center"><sub>Drawn in Sprint 2, before the mechanic app and the outside services. The diagram below is current.</sub></p>

```mermaid
flowchart LR
    driver["Driver app<br/>Flutter"]
    mech["Mechanic app<br/>Flutter"]
    admin["Admin console<br/>React + Vite"]
    phone["Button phone<br/>dials *920*260#"]
    kit["Class's shared toolkit<br/>USSD, SMS, file storage"]
    api["API: FastAPI<br/>auth, vehicles, reminders,<br/>mechanics, job requests,<br/>assistant, USSD"]
    db[("SQLite<br/>on a Docker volume")]
    fcm["Firebase Cloud<br/>Messaging (Android)"]
    mail["Resend<br/>email"]
    llm["Anthropic API<br/>assistant answers"]

    driver -- "HTTPS /api/v1" --> api
    mech -- "HTTPS /api/v1" --> api
    admin -- "HTTPS /api/v1" --> api
    phone -- "USSD" --> kit
    kit -- "signed JSON" --> api
    api -- "SMS, car photos" --> kit
    api --> db
    api -- "push" --> fcm
    api -- "codes and request updates" --> mail
    api -- "chat, no name or location" --> llm

    classDef ours fill:#EEF5F5,stroke:#1e5f66,stroke-width:2px,color:#22313f
    classDef edge fill:#FFFFFF,stroke:#c9d6d8,stroke-width:1px,color:#22313f
    classDef store fill:#1e5f66,stroke:#22313f,color:#FFFFFF
    class api ours
    class driver,mech,admin,phone,kit,fcm,mail,llm edge
    class db store
```

Each module (`auth`, `vehicles`, `service_logs`, `reminders`, `mechanics`, `job_requests`, `assistant`, `ussd` and others) has its own router, service and repository, and modules talk only through services. The reminder engine and the matching engine are plain Python with no web or database code, so their tests run without a server. C4 views, the deployment view and the data model are in [docs/architecture/](docs/architecture/README.md) and [docs/data/schema.md](docs/data/schema.md). The API contract is [docs/api/contract.md](docs/api/contract.md) (Swagger at `/docs`).

**Delivery.** Branches flow `feat/*` → `dev` → `staging` → `main`. Every pull request runs the backend, web, driver-app and mechanic-app checks. A push to `staging` deploys staging through Coolify and smoke-tests it; a `v*.*.*` tag on `main` deploys production after a reviewer approves it ([docs/devops.md](docs/devops.md)).

## How the team split the work

```mermaid
flowchart LR
    subgraph eugene ["Eugene Sewor · architecture, backend, DevOps"]
        eu1["Architecture, data model,<br/>API contract, auth"]
        eu2["Docker, Coolify, CI/CD,<br/>staging and production"]
        eu3["USSD and the shared<br/>toolkit (SMS, storage)"]
        eu4["Job requests, push,<br/>sign-up codes, assistant"]
    end
    subgraph alice ["Alice Iris Kare Acquah · UX and mobile"]
        al1["Personas, workflows,<br/>Figma designs"]
        al2["Driver app: search,<br/>profiles, garage, location"]
        al3["Mechanic app,<br/>English and French"]
    end
    subgraph elise ["Elise Kennedy-Angbo · requirements and admin"]
        el1["Requirements and<br/>decision log"]
        el2["Reminders API"]
        el3["Admin console: listings,<br/>assessment, Add a mechanic"]
        el4["My listing API"]
    end
    subgraph germain ["Germain Emil · reminder rules"]
        ge1["Corolla, Camry and<br/>CR-V rules"]
        ge2["Mileage confirmations"]
        ge3["Account deletion"]
    end
    subgraph isaac ["Isaac · matching and quality"]
        is1["Matching engine,<br/>search and admin APIs"]
        is2["Test plan, risk register,<br/>acceptance cases"]
        is3["72 h availability and<br/>response-time runs"]
        is4["Accessibility checks"]
    end
    subgraph henry ["Henry · Scrum Master"]
        he1["Sprints, board,<br/>reviews and retros"]
        he2["Decisions and<br/>releases"]
    end

    al1 -- "designs" --> al2
    el1 -- "requirements" --> eu1
    ge1 -- "rules" --> el2
    is1 -- "search API" --> al2
    eu1 -- "contract" --> al2
    eu1 -- "contract" --> el3
    is3 -- "results" --> he1

    classDef c fill:#EEF5F5,stroke:#1e5f66,stroke-width:2px,color:#22313f
    class eu1,eu2,eu3,eu4,al1,al2,al3,el1,el2,el3,el4,ge1,ge2,ge3,is1,is2,is3,is4,he1,he2 c
```

The work ran in Scrum sprints from 9 Nov to 17 Dec 2026. Each sprint's review and retrospective is in [docs/scrum/](docs/scrum/). Product and requirements decisions are logged in [docs/requirements/decisions.md](docs/requirements/decisions.md), and architecture decisions in [docs/adr/](docs/adr/README.md).

## The team

<table>
  <tr>
    <td align="center" width="140"><a href="https://github.com/eugene-sew"><img src="https://github.com/eugene-sew.png?size=120" width="96" alt="Eugene Sewor"><br><b>Eugene Sewor</b></a><br><sub>Architecture, backend, DevOps</sub></td>
    <td>Set up the repo, the architecture and the data model, wrote the API contract, and built auth, vehicles, job requests, sign-up codes and password reset. Built the staging and production pipeline on Coolify, the class's shared USSD and SMS toolkit, the USSD menu, push notifications and the AutoCare assistant.</td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/thealiceiris"><img src="https://github.com/thealiceiris.png?size=120" width="96" alt="Alice Iris Kare Acquah"><br><b>Alice Iris Kare Acquah</b></a><br><sub>UX and mobile</sub></td>
    <td>Wrote the personas and workflows with Elise, designed the screens in Figma, and built the driver app's search, profiles, garage and location search, the mechanic app, the Storyset states, and English and French across the apps and the admin console.</td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/Elise-Oyi"><img src="https://github.com/Elise-Oyi.png?size=120" width="96" alt="Elise Kennedy-Angbo"><br><b>Elise Kennedy-Angbo</b></a><br><sub>Requirements and admin console</sub></td>
    <td>Wrote the personas and workflows with Alice, started the product and requirements decision log, built the reminders API, the admin console's listings, listing detail and assessment, complaints and Add a mechanic screens, and the My listing API for mechanics.</td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/germainemil1"><img src="https://github.com/germainemil1.png?size=120" width="96" alt="Germain Emil"><br><b>Germain Emil</b></a><br><sub>Reminder rules</sub></td>
    <td>Wrote the reminder rule spec with Isaac, coded the sourced rules for the Corolla, Camry and CR-V, completed mileage confirmations, aligned the acceptance tests with the requirements, and built account deletion and restoration.</td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/isanamoa"><img src="https://github.com/isanamoa.png?size=120" width="96" alt="Isaac"><br><b>Isaac</b></a><br><sub>Matching and quality</sub></td>
    <td>Wrote the Sprint 1 specs, test plan and risk register with Germain, built the matching engine and the search and admin listing APIs, ran the 72-hour availability run and the response-time run, added accessibility checks, and built the weighted mechanic ranking in #186.</td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/henryolletey"><img src="https://github.com/henryolletey.png?size=120" width="96" alt="Henry"><br><b>Henry</b></a><br><sub>Scrum Master</sub></td>
    <td>Ran the sprints, the board and the backlog, wrote the sprint reviews and retrospectives with their delivery metrics, kept the decision log current, reviewed pull requests and ran the releases.</td>
  </tr>
</table>

## Results

### Availability: 72 hours on staging (NFR-09)

A probe checked three workflows once a minute from 10 Dec 18:00 to 13 Dec 18:00 UTC, from a host separate from the server ([method](docs/test/05-availability-reliability.md), [results](docs/test/09-availability-results.md)).

| Check | Availability | Coverage | Target | Verdict |
|---|---|---|---|---|
| health (`GET /api/health`) | **99.93%** | 100% | at least 99.0% | Met |
| reminder (the demo car's oil rule) | **99.72%** | 100% | at least 99.0% | Met |
| search (brake service in Osu) | **99.54%** | 100% | at least 99.0% | Met |

Every failure was a single minute, and the next minute was up. No check returned an error or a wrong answer; the failures were answers slower than the 2-second limit.

### Response time on staging v0.2.0 (NFR-01)

100 sequential calls per endpoint, then 10 concurrent clients for 60 s, measured on the server from nginx's `$request_time` ([results](docs/test/10-performance-results.md)).

| Scope | Requests | p95 | Under 500 ms | Target | Verdict |
|---|---|---|---|---|---|
| reminders and search | 615 | 110 ms | **99.7%** | at least 95% | Met |
| all three endpoints | 922 | 96 ms | **99.8%** | at least 95% | Met |

## Privacy and safety

| Who could be hurt | What we did |
|---|---|
| Drivers and mechanics who share a phone number | A driver's number reaches a mechanic only after the mechanic accepts, and the mechanic's number reaches only the drivers they accepted. My listing tells mechanics this before they accept. |
| Anyone we text or email | SMS goes through the class toolkit and Nalo, email through Resend; AutoCare never logs the numbers or addresses. A USSD caller's number is blanked 30 days after their request closes. |
| Drivers who leave | A driver can delete their account from the app. Their cars, photos and history go with it, and their name and phone are blanked on the requests they sent. |
| Drivers who trust the assistant too much | It never says a car is safe to drive, and every answer says it isn't a mechanic's inspection. Messages, photos and recordings go to Anthropic to get an answer and are not stored; the driver's name, email and location are not sent, and the app says so before the first photo or recording. 30 messages a day per driver. |
| Drivers and mechanics who get push notifications (Android) | Each phone's push token is stored against its account, removed on sign-out, and sent only to Firebase Cloud Messaging. A notification says the service and the area, or the garage's name; never a driver's name or a phone number. |
| Admins reading assistant usage | The admin page shows counts only (input kinds, topics, urgency, errors, response times), with no text, media or identity. |
| Anyone on the demo | Made-up "DEMO -" listings never text, email or notify anyone. |

The full requirement is NFR-06 in [docs/requirements/ux-and-requirements.md](docs/requirements/ux-and-requirements.md), assessed against Ghana's Data Protection Act, 2012 (Act 843). Risks and their responses are in the [risk register](docs/risk/04-risk-register-v1.md).

## Run it locally

Needs Python 3.11+, Node 20+ and Flutter 3.x.

```bash
make dev-backend    # API on http://localhost:8000 (Swagger at /docs); creates backend/.venv on first run
make dev-web        # admin console on http://localhost:5173; proxies /api to the backend
make dev-mobile     # driver app (pass --dart-define=API_BASE_URL=... if not localhost:8000)
make dev-mechanic   # mechanic app (same API_BASE_URL)
make seed           # create the SQLite database and load data/seed (safe to re-run)
```

Checks, as CI runs them:

```bash
make test           # backend pytest + web Vitest
make test-mobile    # driver app widget tests
make test-mechanic  # mechanic app widget tests
make lint           # ruff + ESLint + TypeScript
make lint-mobile    # flutter analyze
```

Configuration comes from environment variables; see [backend/.env.example](backend/.env.example). Without the toolkit, email, Firebase or Anthropic settings, those features switch themselves off and the rest of the app works. Sign-up only creates drivers; to create an admin:

```bash
cd backend && .venv/bin/python -m app.modules.auth.cli --name "Nkenten Admin" --email admin@example.com --role admin
```

To run `dev` with every open pull request merged in, on your own machine only: `scripts/preview-all.sh`.

## Where things are

| Path | What it holds |
|---|---|
| [`backend/`](backend/) | FastAPI app (`app/core`, `app/modules/<module>`) and tests (unit, API, acceptance) |
| [`mobile/`](mobile/) | Driver app (Flutter, Clean Architecture and BLoC, [ADR-006](docs/adr/006-flutter-clean-architecture-bloc.md)) |
| [`mechanic/`](mechanic/) | Mechanic app (Flutter), sharing code with `mobile/` |
| [`web/`](web/) | Admin console (React, TypeScript, Vite) |
| [`data/seed/`](data/seed/) | Vehicle catalogue, maintenance rules, demo mechanics |
| [`ml/`](ml/) · [`docs/ml/`](docs/ml/) | Engine-sound classifier, its datasets and model card |
| [`tools/`](tools/) | Availability probe and response-time bench, with their raw runs |
| [`docs/requirements/`](docs/requirements/) | Personas, workflows, user stories, requirements, decision log |
| [`docs/architecture/`](docs/architecture/README.md) · [`docs/adr/`](docs/adr/README.md) | C4 and deployment views, architecture decisions |
| [`docs/api/`](docs/api/contract.md) · [`docs/data/`](docs/data/schema.md) | API contract and data model |
| [`docs/rules/`](docs/rules/) | Reminder rule and mechanic matching specs |
| [`docs/test/`](docs/test/) · [`docs/risk/`](docs/risk/) | Test plan, acceptance cases, availability and response-time results, risk register |
| [`docs/scrum/`](docs/scrum/) | Sprint reviews and retrospectives |
| [UI designs in Figma](https://www.figma.com/design/JnVicS805fFgcOiNPTDPW6/Nkenten-AutoCare?node-id=48-60) | Source of truth for the screens |

How we work (branches, commits, reviews) is in [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md), and environments and the pipeline in [docs/devops.md](docs/devops.md).

## Limits and next steps

- **The weighted ranking isn't switched on.** It is ready in [#186](https://github.com/ASU-MICS-2028/se-company-b-capstone/pull/186); the app ranks by distance after the assessment filters.
- **Usability testing is under way.** Usability testing and a questionnaire are running with drivers (NFR-03, [#147](https://github.com/ASU-MICS-2028/se-company-b-capstone/issues/147)); the results will be added to `docs/test/`.
- **Offline saving is designed, not built** ([ADR-007](docs/adr/007-offline-first-and-ussd.md)): the app needs a connection to save a service log.
- **Push notifications are Android only.** iOS users get SMS and email.
- **The engine-sound model isn't deployed**, because its training data can't be redistributed; the assistant works without it.
- **Complaints in the admin console show sample data.** The complaints API isn't built.
- **Reminder rules cover three models.** Other cars can be entered, but show "Schedule unknown".
