# DevOps: environments and pipeline

## Environments

| Environment | Branch | Where | Data | Purpose |
|---|---|---|---|---|
| **dev** | `dev` + work branches | Developer laptops (`make dev-backend`, `make dev-web`, `make dev-mobile`) | Local SQLite + seed data | Build and integrate features |
| **staging** | `staging` | <https://autocare.mesorablocks.online>, Coolify on the team's Contabo VPS ([ADR-004](adr/004-containerised-deployment.md)) | Seed / labelled demo data only | Demo candidate, class reviews, usability tests |
| **production** | `main` (tagged) | Same Coolify server, separate app (later) | Demo data for the final presentation | Final demo, 18 Dec |

Staging and production run the same Docker images and differ only in configuration (env vars and secrets).

## Pipeline

```mermaid
flowchart LR
  PR[PR into dev] --> CI[CI: lint, test, build]
  CI --> D[dev]
  D -->|PR + review| S[staging]
  S -->|push| DS[deploy-staging.yml<br/>Coolify redeploy, smoke test]
  S -->|PR + review| M[main]
  M -->|tag vX.Y.Z| DP[deploy-prod.yml<br/>promote staging image, deploy, smoke test]
```

### Today

- `ci-backend.yml`: ruff, pytest (unit, api, acceptance; `@pending` skipped), coverage report, JUnit artifact.
- `ci-web.yml`: ESLint, `tsc` type-check, Vitest, `vite build`.
- `ci-mobile.yml`: `flutter analyze`, `flutter test`.
- `branch-policy.yml`: PRs into `staging` must come from `dev`; PRs into `main` from `staging` or `hotfix/*`.
- `deploy-staging.yml`: on push to `staging` (or manual run), asks Coolify to redeploy, waits for the build, then smoke-tests the public URL. See [Staging deploy](#staging-deploy).
- `deploy-prod.yml`: **placeholder**, manual trigger only.

### Planned

1. **Docker images.** `backend/Dockerfile` (uvicorn) and `web/Dockerfile` (`vite build` served by nginx, which also reverse-proxies `/api`). Images are pushed to GHCR (`ghcr.io/asu-mics-2028/autocare-{api,web}`), tagged `sha-<short>`.
2. **Staging images in GHCR.** Coolify currently builds on the server. Building once in Actions and pushing to GHCR lets production reuse the exact staging image.
3. **Production deploy.** On tag `vX.Y.Z` on `main`: retag the staging-tested image (no rebuild), deploy, smoke test. A GitHub Environment `production` with required reviewer approval gates it.
4. **GitHub Environments and secrets.** `staging` and `production` environments, each holding its own secrets (for example `DEPLOY_HOST`, `DEPLOY_SSH_KEY` or a platform API token, `DATABASE_URL`, `SECRET_KEY`). Secrets are never committed. `backend/.env.example` lists the variable names only.
5. **Release tagging.** After a `staging` → `main` merge: `git tag -a v0.1.0 -m "Sprint 1" && git push origin v0.1.0`. Use SemVer: minor per sprint, patch per hotfix.
6. **SQLite in hosted envs.** The DB file lives on a persistent volume and is re-seeded on staging deploys. Moving to Postgres is covered by ADR-003.

## Hosting: Coolify on Contabo

Decided 2026-11-27 ([ADR-004](adr/004-containerised-deployment.md)). The stack is defined in [`docker-compose.yml`](../docker-compose.yml):

| Service | Image | What it does |
|---|---|---|
| `api` | `backend/Dockerfile` (Python 3.12 slim, non-root) | On start: `python -m app.seed` (validated, idempotent), then uvicorn on :8000. SQLite at `/data/autocare.db` on the `autocare-data` volume, so data survives redeploys. |
| `web` | `web/Dockerfile` (Node build → nginx) | Serves the SPA. Forwards `/api/*`, `/docs` and `/openapi.json` to `api`, so everything is same-origin and needs no CORS. |

### Who owns what

| Thing | Owner | Where |
|---|---|---|
| Contabo VPS (62.171.173.51) and its Coolify install | Eugene (shared with his other projects, so never touch other apps on it) | <https://coolify.ernejoyson.com> |
| Coolify project "Nkenten AutoCare", app `autocare-staging` | Eugene | Coolify → Projects |
| Domain `autocare.mesorablocks.online` | Eugene (wildcard DNS `*.mesorablocks.online` → the VPS, at Hostinger) | Hostinger DNS |
| Staging env vars (`SECRET_KEY`, `APP_ENV`, `DEMO_MODE`) | Eugene | Coolify → app → Environment Variables |
| GitHub secret `COOLIFY_TOKEN` (deploy-only API token) | Eugene | Repo → Settings → Secrets → Actions |

Anyone who needs a redeploy, logs or an env change asks Eugene. If the token leaks, revoke it in Coolify (Keys & Tokens) and set a new one with `gh secret set COOLIFY_TOKEN`.

### Staging deploy

Merging into `staging` runs `deploy-staging.yml`:

1. `POST /api/v1/deploy` on Coolify for the `autocare-staging` app (Coolify pulls `staging` and builds `docker-compose.yml`).
2. Polls the deployment until it is `finished` (fails on `failed`).
3. Smoke test against `https://autocare.mesorablocks.online`. `curl` checks the TLS certificate and hostname, so Traefik's self-signed default certificate fails the job. It also checks that `/api/health` returns `status: ok` and `db: ok`, that `/` and `/docs` load, and that the seeded vehicle catalogue is non-empty.

Run it again by hand from Actions → Deploy staging → Run workflow.

### One-time Coolify setup (staging)

Done on 2026-12-03. Kept here so the setup can be rebuilt.


1. **Projects → New → Environment `staging` → New resource → Public/Private GitHub repo** `ASU-MICS-2028/se-company-b-capstone`.
2. **Build pack:** Docker Compose. **Compose file:** `/docker-compose.yml`. **Branch:** `staging`.
3. **Domain:** set it on the `web` service, port 80 (`https://autocare.mesorablocks.online`). Coolify issues the Let's Encrypt certificate.
4. **Environment variables:**
   - `SECRET_KEY`: a long random string, `python -c "import secrets; print(secrets.token_urlsafe(48))"`. Required: the API refuses to start in staging without it.
   - `APP_ENV`: `staging` (default)
   - `DEMO_MODE`: `true` (default)
5. **Deploy.** Coolify's *Auto deploy* needs a webhook or GitHub App, and this app has neither, so `deploy-staging.yml` triggers deploys instead. Create an API token with *deploy* permission (Keys & Tokens) and store it as the `COOLIFY_TOKEN` repo secret.

### Releasing to staging

`dev` → PR into `staging` (needs 1 review and the `branch-policy` check) → merge → `deploy-staging.yml` redeploys and smoke-tests. Check by hand: <https://autocare.mesorablocks.online/api/health> returns `{"status":"ok",...,"db":"ok"}`, and Swagger is at `/docs`.

### Run the same stack locally

```bash
SECRET_KEY=local docker compose up --build
docker compose exec web wget -qO- http://127.0.0.1/api/health
```

Add `ports: ["8080:80"]` under `web` in a local override if you want it in the browser. The committed file only uses `expose`, so Coolify's proxy owns the ports.
