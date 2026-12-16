# Nkenten AutoCare

[![Backend CI](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-backend.yml/badge.svg?branch=dev)](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-backend.yml)
[![Web CI](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-web.yml/badge.svg?branch=dev)](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-web.yml)
[![Mobile CI](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-mobile.yml/badge.svg?branch=dev)](https://github.com/ASU-MICS-2028/se-company-b-capstone/actions/workflows/ci-mobile.yml)

A web and mobile app for Ghanaian car owners to keep a vehicle service history, get explainable maintenance reminders, and find nearby assessed mechanics.
ICS 530 Software Engineering Essentials team project by Nkenten Technologies.

MVP vehicles: Toyota Corolla, Toyota Camry, Honda CR-V (other vehicles can be entered manually).
MVP screens: register vehicle, log service, reminder view, mechanic search, mechanic profile.

## Team and lanes

| Member | Lane |
|---|---|
| Henry | Scrum Master: check-ins, sprint planning, board and backlog |
| Eugene | Architecture, data, repo and DevOps |
| Alice & Elise | Personas, user stories and acceptance criteria, wireframes, requirements |
| Germain & Isaac | Reminder rule spec, mechanic matching spec, seed data, test plan, risk register, availability/reliability formulas |

## Stack

- **Backend:** FastAPI (Python 3.11+), SQLAlchemy 2.x, Pydantic v2, SQLite
- **Web:** React + Vite + TypeScript
- **Mobile:** Flutter (Dart): the driver app in `mobile/` and the mechanic app in `mechanic/`
- **Tooling:** ruff, pytest, pytest-bdd, pytest-cov; ESLint, Vitest, React Testing Library; `flutter analyze`, `flutter test`

## Run locally

Prerequisites: Python 3.11+ (the Makefile uses `python3.12`; override with `make PYTHON=python3.11 ...`), Node 20+, npm, and Flutter 3.x (for mobile).

```bash
make dev-backend    # creates backend/.venv on first run, serves http://localhost:8000 (Swagger at /docs)
make dev-web        # installs web/node_modules on first run, serves http://localhost:5173 (alias: make dev-frontend)
make dev-mobile     # runs the driver app in mobile/ (pass API_BASE_URL via --dart-define if not localhost:8000)
make dev-mechanic   # runs the mechanic app in mechanic/ (same API_BASE_URL)
```

Open http://localhost:5173. The home page shows the API health check. The Vite dev server proxies `/api` to the backend.

Other targets:

```bash
make test         # backend pytest (skips @pending) + web Vitest
make test-mobile  # Flutter widget tests, driver app
make test-mechanic  # Flutter widget tests, mechanic app
make lint         # ruff + ESLint + TypeScript type-check
make lint-mobile  # flutter analyze
make seed         # create the SQLite DB and load data/seed (safe to re-run)
```

Backend config comes from environment variables. See [backend/.env.example](backend/.env.example).

Sign-up only creates drivers. To create an admin (or mechanic) account locally:

```bash
cd backend && .venv/bin/python -m app.modules.auth.cli --name "Nkenten Admin" --email admin@example.com --role admin
```

## How we work

Branching (`main` ← `staging` ← `dev` ← `feat/<issue>-...`), conventional commits, PR rules and review: see [docs/CONTRIBUTING.md](docs/CONTRIBUTING.md).

## Docs

| Doc | Status |
|---|---|
| [Contributing and branching](docs/CONTRIBUTING.md) | ✅ |
| [DevOps: environments and pipeline](docs/devops.md) | ✅ |
| [Architecture decisions (ADRs)](docs/adr/) | ✅ |
| [Product and requirements decisions](docs/requirements/decisions.md) | ✅ Living log |
| [C4 diagrams and deployment view](docs/architecture/) | ✅ |
| [UI designs in Figma (Nkenten AutoCare)](https://www.figma.com/design/JnVicS805fFgcOiNPTDPW6/Nkenten-AutoCare?node-id=48-60): mobile screens A to G and the v2 components | ✅ Source of truth for screens |
| [Data schema (ER diagram)](docs/data/schema.md) | ✅ |
| [API contract v1](docs/api/contract.md) (Swagger at `/docs`) | Draft for review |
| [Testing strategy](docs/testing.md) | Sprint 1, in progress |
| [Intelligence and quality package (index)](docs/README.md) | ✅ Sprint 1 |
| [Reminder rule spec](docs/rules/01-reminder-rule-spec.md) | ✅ Sprint 1 |
| [Mechanic matching spec](docs/rules/02-mechanic-matching-spec.md) | ✅ Sprint 1 |
| [Test plan outline](docs/test/03-test-plan-outline.md) | ✅ Sprint 1 |
| [Availability and reliability formulas](docs/test/05-availability-reliability.md) | ✅ Sprint 1 |
| [Availability run results, 10–13 Dec (NFR-09)](docs/test/09-availability-results.md) | ✅ Met |
| [Risk register v1](docs/risk/04-risk-register-v1.md) ([CSV](docs/risk/risk-register-v1.csv)) | ✅ Sprint 1 |
| [Seed data: vehicles, rules, mechanics](data/seed/) | ✅ Sprint 1 |
| [Source material](docs/source/) | Brief and proposal |

## Repo layout

```
backend/   FastAPI app (app/core, app/modules/<module>) and tests (unit, api, acceptance)
web/       React + Vite SPA
mobile/    Flutter mobile app (iOS / Android)
docs/      architecture, adr, api, data, source
data/seed/ JSON seed files
.github/   CI workflows, issue and PR templates
```
