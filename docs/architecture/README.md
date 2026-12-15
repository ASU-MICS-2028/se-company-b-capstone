# Architecture

Decisions behind this architecture are recorded in [../adr/](../adr/) (`ADR-001` through `ADR-007`).

## Cloud & System Architecture Diagram

![Nkenten AutoCare — Cloud & System Architecture](system-architecture.svg)

*Exports:* [Vector SVG](system-architecture.svg) · [High-res PNG (for slides/reports)](system-architecture.png)

The diagram shows the driver app, admin console, API, and deployment pipeline.

- **Modular Monolith ([ADR-001](../adr/001-modular-monolith.md)):** Single FastAPI (`autocare-api`) process partitioned into five bounded domain modules (`auth`, `vehicles`, `service_logs`, `reminders`, `mechanics` + admin) communicating strictly via in-process `service.py` calls.
- **Layered / Light Hexagonal Core ([ADR-002](../adr/002-layered-modules.md)):** Strict inward flow (`router.py`/`schemas.py` → `service.py` → `repository.py` + pure Python `reminders/engine.py` & `mechanics/matching.py` with zero FastAPI/SQLAlchemy imports).
- **SQLite behind Repositories ([ADR-003](../adr/003-sqlite-behind-repositories.md)):** SQLite file (`/data/autocare.db`) on a persistent Docker volume (`autocare-data`) behind SQLAlchemy 2.x portable types and `PRAGMA foreign_keys=ON`, with a clean post-MVP swap seam to Managed PostgreSQL + Alembic via `DATABASE_URL`.
- **Containerised Deployment ([ADR-004](../adr/004-containerised-deployment.md)).** Coolify builds and runs Docker Compose on Contabo. Traefik terminates TLS and forwards traffic to nginx, which serves the React/Vite admin console and proxies API requests to FastAPI. Staging is live and the production stack is planned.
- **Design Patterns ([ADR-005](../adr/005-design-patterns.md)):** Repository pattern (`repository.py`), Strategy pattern (rule conditions/anchors and mechanic ranking), and FastAPI `Depends` Dependency Injection (`DbSession`, `Settings`, `CurrentUser`, `Clock`).
- **Flutter driver app ([ADR-006](../adr/006-flutter-clean-architecture-bloc.md)).** Feature modules use Clean Architecture and BLoC. The iOS and Android app calls `/api/v1/*` over HTTPS.
- **Offline saving ([ADR-007](../adr/007-offline-first-and-ussd.md), proposed).** The design saves service logs and odometer readings to local SQLite and syncs them when connectivity returns. USSD search is live: a driver without data dials the class's shared gateway (`*920*260#`, option 0, D-011) and finds a checked mechanic (#188). Sending the request to the mechanic by SMS is future work (#214).

---

## C4 Views (Mermaid)

Diagrams below use Mermaid C4 syntax so they also render natively as text-based views on GitHub.

### Level 1: System context

```mermaid
C4Context
  title Nkenten AutoCare: system context

  Person(driver, "Driver (Ama)", "Car owner. Registers vehicles, logs services, sees reminders, searches mechanics.")
  Person(mechanic, "Mechanic (Kojo)", "Garage or roadside mechanic. Listed with assessed and self-reported services. Manages their listing and requests in the app.")
  Person(admin, "Nkenten admin", "Reviews listings, updates assessment and availability, handles complaints.")

  System(autocare, "Nkenten AutoCare", "Service history, explainable maintenance reminders, assessed mechanic search.")

  System_Ext(manuals, "Manufacturer maintenance guides", "Toyota US and Honda Canada schedules. Curated into the rule seed, not called at runtime.")
  System_Ext(geo, "Phone location services", "Optional, consent-based device location.")
  System_Ext(kit, "Shared class toolkit", "kit.mesorablocks.online. SMS (Nalo) and file storage (Cloudflare R2) behind one app id and secret.")
  System_Ext(ussd, "Shared USSD gateway", "ussd.mesorablocks.online, *920*260#, AutoCare is option 0 (D-011). For drivers without mobile data.")
  System_Ext(maps, "Maps / geocoding service (future)", "Map view and address lookup. MVP uses a fixed neighbourhood list.")

  Rel(driver, autocare, "Uses the Flutter app", "iOS / Android, HTTPS")
  Rel(admin, autocare, "Uses the admin console", "Browser, HTTPS")
  Rel(mechanic, autocare, "Uses My listing and Requests in the app (#194); account created by Nkenten with a one-time code sent by SMS (D-015)", "iOS / Android, HTTPS")
  Rel(driver, ussd, "Dials to find a mechanic without data", "USSD")
  Rel(ussd, autocare, "Forwards each USSD step", "POST /api/v1/ussd, HMAC-signed")
  Rel(autocare, geo, "App requests location after user action", "iOS / Android location API")
  Rel(manuals, autocare, "Thresholds and sources, curated by G&I", "Seed JSON")
  Rel(autocare, kit, "Sends job and sign-in SMS, stores car photos", "HTTPS API, X-App-Secret")
  Rel(autocare, maps, "Geocodes, shows maps (future)", "HTTPS API")
```

**Drivers** use the Flutter app on iOS or Android. **Admins** use the browser-based admin console. They maintain mechanic assessments and availability, and drivers can use the local demo contact dialog for fictional mechanics. G&I curate maintenance thresholds from manufacturer guides into `maintenance_rules.json`. A driver can choose a named neighbourhood or grant permission for a one-off phone location reading, which stays in memory. Drivers without mobile data can search by USSD through the shared gateway. Mechanics manage their listing and job requests in the app. The shared toolkit sends job and sign-in SMS and stores car photos. WhatsApp notifications and maps are planned beyond the MVP.

### Level 2: Containers

```mermaid
C4Container
  title Nkenten AutoCare: containers

  Person(driver, "Driver (Ama)")
  Person(admin, "Nkenten admin")

  System_Boundary(autocare, "Nkenten AutoCare") {
    Container(spa, "Admin console (SPA)", "React, Vite, TypeScript", "Staff manage mechanic listings, assessments, and availability.")
    Container(mobile, "Mobile app", "Flutter (iOS / Android)", "Driver mobile client for vehicle registration, service logs, reminders, and mechanic search.")
    Container(api, "API", "Python 3.12, FastAPI, SQLAlchemy", "Modules: auth, vehicles, service_logs, reminders (rule engine), mechanics (matching engine), admin")
    ContainerDb(db, "Database", "SQLite file", "Users, vehicles, odometer readings, service logs, catalogue, rules, sources, mechanics, assessments")
    Container(seed, "Seed loader", "Python CLI (make seed)", "Validates and imports data/seed JSON")
  }

  Rel(driver, mobile, "Uses", "iOS / Android")
  Rel(admin, spa, "Uses", "HTTPS")
  Rel(spa, api, "Calls /api/v1/*", "HTTPS, JSON, bearer token")
  Rel(mobile, api, "Calls /api/v1/*", "HTTPS, JSON, bearer token")
  Rel(api, db, "Reads and writes", "SQLAlchemy, SQL")
  Rel(seed, db, "Inserts catalogue, rules, mechanics", "SQLAlchemy, SQL")
```

Vite serves the **admin console** in development and proxies `/api`. On the VPS, Traefik terminates HTTPS and forwards both admin browser and Flutter traffic to nginx. Nginx serves the console and proxies `/api/*`, `/docs`, and `/openapi.json` to FastAPI. Authenticated calls use HMAC-SHA256-signed bearer tokens.

The **API** is a modular monolith (ADR-001). Its modules follow router → service → repository and keep the engines in pure Python (ADR-002). The **reminder engine** computes states on request from service history and odometer readings. The **matching engine** filters and ranks mechanics from one snapshot. The seed loader creates and fills the server **SQLite** database (ADR-003), loading vehicles, then rules, then mechanics. Mechanic fixtures load in demo and test environments.

### Deployment view

```mermaid
flowchart TB
  subgraph laptop["Local development"]
    vite["Vite admin console :5173"] -->|proxy /api| uv["uvicorn :8000"]
    flutter["Flutter driver app"] -->|local API| uv
    uv --> sqlite1[("Local SQLite + seed")]
  end
  subgraph vps["Contabo VPS · Coolify"]
    ingress["Traefik · HTTPS ingress"]
    subgraph stg["Staging · autocare.mesorablocks.online · live"]
      nginx1["nginx :80 · admin SPA"] -->|"/api/*, /docs, /openapi.json"| api1["FastAPI :8000"]
      api1 --> sqlite2[("Staging SQLite volume")]
    end
    subgraph prd["Production · autocare-prod.mesorablocks.online · planned"]
      nginx2["nginx :80 · admin SPA"] -->|API proxy| api2["FastAPI :8000"]
      api2 --> sqlite3[("Separate production SQLite volume")]
    end
    ingress --> nginx1
    ingress -.-> nginx2
  end
  driver["Flutter driver app"] -->|"HTTPS /api/v1/*"| ingress
  admin["Admin browser"] -->|HTTPS| ingress
  staging["GitHub Actions · push to staging"] -->|"POST /api/v1/deploy"| stg
  release["GitHub Actions · vX.Y.Z tag on main + reviewer approval"] -.->|"POST /api/v1/deploy · planned"| prd
```

The branch flow is work branch → `dev` → `staging` → `main`. A push to `staging` runs `deploy-staging.yml`. GitHub Actions calls Coolify's `POST /api/v1/deploy` using the `COOLIFY_TOKEN` secret, then waits for the build. Coolify tracks the public repository and builds Docker Compose on the VPS. GitHub Actions triggers the deploy through the API. GHCR is planned. On startup the API runs the idempotent seed loader, then starts uvicorn as non-root UID 10001.

**Staging** runs at `https://autocare.mesorablocks.online` with a live Let's Encrypt certificate. The workflow verifies TLS and checks that `/api/health` reports `status: ok` and `db: ok`, that `/` and `/docs` load, and that `/api/v1/vehicle-models` returns a non-empty catalogue.

**Production** is planned at `https://autocare-prod.mesorablocks.online`. A `vX.Y.Z` tag on the tip of `main` and approval in the GitHub `production` environment will trigger the Coolify build and the same smoke checks. Coolify will issue TLS on first deploy. Each app has its own secrets and app-prefixed SQLite volume. Both use demo data for the final presentation.

Traefik access logging is disabled. Nginx logs paths without query strings, and uvicorn redacts `lat` and `lng`. See [DevOps environments and pipeline](../devops.md).
