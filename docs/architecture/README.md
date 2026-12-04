# Architecture

Decisions behind this architecture are recorded in [../adr/](../adr/) (`ADR-001` through `ADR-005`).

## Cloud & System Architecture Diagram

![Nkenten AutoCare — Cloud & System Architecture](system-architecture.svg)

*Exports:* [Vector SVG](system-architecture.svg) · [High-res PNG (for slides/reports)](system-architecture.png)

This end-to-end architecture diagram consolidates all five accepted ADRs into one view:

- **Modular Monolith ([ADR-001](../adr/001-modular-monolith.md)):** Single FastAPI (`autocare-api`) process partitioned into five bounded domain modules (`auth`, `vehicles`, `service_logs`, `reminders`, `mechanics` + admin) communicating strictly via in-process `service.py` calls.
- **Layered / Light Hexagonal Core ([ADR-002](../adr/002-layered-modules.md)):** Strict inward flow (`router.py`/`schemas.py` → `service.py` → `repository.py` + pure Python `reminders/engine.py` & `mechanics/matching.py` with zero FastAPI/SQLAlchemy imports).
- **SQLite behind Repositories ([ADR-003](../adr/003-sqlite-behind-repositories.md)):** SQLite file (`/data/autocare.db`) on a persistent Docker volume (`autocare-data`) behind SQLAlchemy 2.x portable types and `PRAGMA foreign_keys=ON`, with a clean post-MVP swap seam to Managed PostgreSQL + Alembic via `DATABASE_URL`.
- **Containerised Deployment ([ADR-004](../adr/004-containerised-deployment.md)):** Self-hosted on the team's **Contabo VPS running Coolify** (Traefik ingress + automatic Let's Encrypt TLS), running two Docker Compose containers (`autocare-web` nginx serving the React/Vite SPA and same-origin proxying `/api/*`, plus `autocare-api` running idempotent `app.seed` + uvicorn `:8000`) across isolated `staging` and `production` stacks.
- **Design Patterns ([ADR-005](../adr/005-design-patterns.md)):** Repository pattern (`repository.py`), Strategy pattern (rule conditions/anchors and mechanic ranking), and FastAPI `Depends` Dependency Injection (`DbSession`, `Settings`, `CurrentUser`, `Clock`).

---

## C4 Views (Mermaid)

Diagrams below use Mermaid C4 syntax so they also render natively as text-based views on GitHub.

### Level 1: System context

```mermaid
C4Context
  title Nkenten AutoCare: system context

  Person(driver, "Driver (Ama)", "Car owner. Registers vehicles, logs services, sees reminders, searches mechanics.")
  Person(mechanic, "Mechanic (Kojo)", "Garage or roadside mechanic. Listed with assessed and self-reported services.")
  Person(admin, "Nkenten admin", "Reviews listings, updates assessment and availability, handles complaints.")

  System(autocare, "Nkenten AutoCare", "Service history, explainable maintenance reminders, assessed mechanic search.")

  System_Ext(manuals, "Manufacturer maintenance guides", "Toyota US and Honda Canada schedules. Curated into the rule seed, not called at runtime.")
  System_Ext(geo, "Browser geolocation", "Optional, consent-based device location.")
  System_Ext(sms, "SMS / WhatsApp gateway (future)", "Reminder notifications and mechanic contact. Not in MVP.")
  System_Ext(maps, "Maps / geocoding service (future)", "Map view and address lookup. MVP uses a fixed neighbourhood list.")

  Rel(driver, autocare, "Uses", "HTTPS, browser")
  Rel(admin, autocare, "Administers", "HTTPS, browser")
  Rel(mechanic, autocare, "Is listed in; contacted via demo dialog", "")
  Rel(autocare, geo, "Requests location after user action", "Browser API")
  Rel(manuals, autocare, "Thresholds and sources, curated by G&I", "Seed JSON")
  Rel(autocare, sms, "Sends reminders (future)", "HTTPS API")
  Rel(autocare, maps, "Geocodes, shows maps (future)", "HTTPS API")
```

AutoCare is a single system used through the browser by **drivers** (persona Ama) and **admins**. **Mechanics** (persona Kojo) are listed in the system. In the MVP they don't log in: admins maintain their assessment and availability, and drivers "contact" fictional demo mechanics through a local dialog, with no real phone numbers. Maintenance thresholds come from **manufacturer guides**, but G&I curate them into `maintenance_rules.json`. The app never fetches them live. Location is either a named neighbourhood or a one-off **browser geolocation** reading, kept in memory only. SMS/WhatsApp notifications and a maps provider are marked *future* and are outside the MVP scope.

### Level 2: Containers

```mermaid
C4Container
  title Nkenten AutoCare: containers

  Person(driver, "Driver (Ama)")
  Person(admin, "Nkenten admin")

  System_Boundary(autocare, "Nkenten AutoCare") {
    Container(spa, "Web app (SPA)", "React, Vite, TypeScript", "MVP screens plus admin tables. Mobile-first, accessible labels.")
    Container(mobile, "Mobile app", "Flutter (iOS / Android)", "Driver mobile client for vehicle registration, service logs, reminders, and mechanic search.")
    Container(api, "API", "Python 3.12, FastAPI, SQLAlchemy", "Modules: auth, vehicles, service_logs, reminders (rule engine), mechanics (matching engine), admin")
    ContainerDb(db, "Database", "SQLite file", "Users, vehicles, odometer readings, service logs, catalogue, rules, sources, mechanics, assessments")
    Container(seed, "Seed loader", "Python CLI (make seed)", "Validates and imports data/seed JSON")
  }

  Rel(driver, spa, "Uses", "HTTPS")
  Rel(driver, mobile, "Uses", "iOS / Android")
  Rel(admin, spa, "Uses", "HTTPS")
  Rel(spa, api, "Calls /api/v1/*", "HTTPS, JSON, bearer token")
  Rel(mobile, api, "Calls /api/v1/*", "HTTPS, JSON, bearer token")
  Rel(api, db, "Reads and writes", "SQLAlchemy, SQL")
  Rel(seed, db, "Inserts catalogue, rules, mechanics", "SQLAlchemy, SQL")
```

The **SPA** is static files. In development Vite serves them and proxies `/api` to the API; in hosted environments nginx does the same (ADR-004). Every interaction is a JSON call to the **API**, a modular monolith (ADR-001) whose modules follow router → service → repository, with the two engines kept as pure Python (ADR-002). The **reminder engine** evaluates rules against service history and odometer readings on each request. Reminder states are computed, not stored. The **matching engine** filters and ranks mechanics from one snapshot. The **SQLite** database (ADR-003) is created and filled by the **seed loader**. It loads vehicles, then rules, then mechanics, and loads mechanics only in demo and test environments.

### Deployment view

```mermaid
flowchart TB
  subgraph laptop["Dev: each laptop"]
    vite["Vite dev server :5173"] -->|proxy /api| uv["uvicorn --reload :8000"]
    uv --> sqlite1[("autocare.db + seed")]
  end
  subgraph stg["Staging: Contabo VPS + Coolify (ADR-004)"]
    nginx1["autocare-web (nginx + built SPA)"] -->|/api| api1["autocare-api container"]
    api1 --> sqlite2[("SQLite on autocare-data volume")]
  end
  subgraph prd["Production: Contabo VPS + Coolify (ADR-004)"]
    nginx2["autocare-web"] -->|/api| api2["autocare-api"]
    api2 --> sqlite3[("SQLite on autocare-data-prod volume")]
  end
  gh["GitHub Actions + Coolify / GHCR"] -->|push to staging| stg
  gh -->|tag vX.Y.Z on main, approval| prd
```

Three environments run the same code. **Dev** runs natively (or locally via Docker Compose) with a local SQLite file. **Staging** and **production** run the same two container images as separate Docker Compose apps on the team's **Contabo VPS managed by Coolify** (ADR-004), differing only in environment variables, secrets, and persistent volumes. Staging auto-deploys on every push to `staging`; production updates only when a release tag (`vX.Y.Z`) on `main` is approved. See [../devops.md](../devops.md).
