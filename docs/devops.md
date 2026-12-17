# DevOps: environments and pipeline

## Environments

| Environment | Branch | Where | Data | Purpose |
|---|---|---|---|---|
| **dev** | `dev` + work branches | Developer laptops (`make dev-backend`, `make dev-web`, `make dev-mobile`) | Local SQLite + seed data | Build and integrate features |
| **staging** | `staging` | <https://autocare.mesorablocks.online>, Coolify on the team's Contabo VPS ([ADR-004](adr/004-containerised-deployment.md)) | Seed / labelled demo data only | Demo candidate, class reviews, usability tests |
| **production** | `main` (tagged) | <https://autocare-prod.mesorablocks.online>, same Coolify server, separate app `autocare-production` | Demo data for the final presentation | Final demo, 18 Dec |

Staging and production run the same Docker images and differ only in configuration (env vars and secrets).

## Pipeline

```mermaid
flowchart LR
  PR[PR into dev] --> CI[CI: lint, test, build]
  CI --> D[dev]
  D -->|PR + review| S[staging]
  S -->|push| DS[deploy-staging.yml<br/>Coolify redeploy, smoke test]
  S -->|PR + review| M[main]
  M -->|tag vX.Y.Z| DP[deploy-prod.yml<br/>approval, Coolify redeploy, smoke test]
```

### Today

- `ci-backend.yml`: ruff, pytest (unit, api, acceptance; `@pending` skipped), coverage report, JUnit artifact.
- `ci-web.yml`: ESLint, `tsc` type-check, Vitest, `vite build`.
- `ci-mobile.yml`: `flutter analyze`, `flutter test`.
- `branch-policy.yml`: PRs into `staging` must come from `dev`; PRs into `main` from `staging` or `hotfix/*`.
- `deploy-staging.yml`: on push to `staging` (or manual run), asks Coolify to redeploy, waits for the build, then smoke-tests the public URL. See [Staging deploy](#staging-deploy).
- `deploy-prod.yml`: on a `vX.Y.Z` tag at the tip of `main`, waits for approval in the `production` environment, asks Coolify to redeploy, then smoke-tests. See [Production deploy](#production-deploy).

### Planned

1. **Docker images.** `backend/Dockerfile` (uvicorn) and `web/Dockerfile` (`vite build` served by nginx, which also reverse-proxies `/api`). Images are pushed to GHCR (`ghcr.io/asu-mics-2028/autocare-{api,web}`), tagged `sha-<short>`.
2. **Staging images in GHCR.** Coolify currently builds on the server. Building once in Actions and pushing to GHCR lets production reuse the exact staging image.
3. **Promote images, don't rebuild.** Production rebuilds `main` on the server today. With GHCR images, production would retag the image staging tested.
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
| Coolify app `autocare-production` (`2gaslxb1pkmftxe8b7cy03jc`) | Eugene | Coolify → Nkenten AutoCare → production |
| Domain `autocare-prod.mesorablocks.online` | Eugene (same wildcard DNS) | Hostinger DNS |
| Staging and production env vars (`SECRET_KEY`, `APP_ENV`, `DEMO_MODE`, `USSD_GATEWAY_SECRET`, `TOOLKIT_APP_ID`, `TOOLKIT_APP_SECRET`). Each app has its own `SECRET_KEY` and its own toolkit app (R-14). | Eugene | Coolify → app → Environment Variables |
| GitHub secret `COOLIFY_TOKEN` (deploy-only API token) | Eugene | Repo → Settings → Secrets → Actions |
| GitHub environment `production`: required reviewers, `v*` tags only, optional `COOLIFY_PROD_TOKEN` | Eugene | Repo → Settings → Environments |

Anyone who needs a redeploy, logs or an env change asks Eugene. If the token leaks, revoke it in Coolify (Keys & Tokens) and set a new one with `gh secret set COOLIFY_TOKEN`.

### Staging deploy

Merging into `staging` runs `deploy-staging.yml`:

1. `POST /api/v1/deploy` on Coolify for the `autocare-staging` app (Coolify pulls `staging` and builds `docker-compose.yml`).
2. Polls the deployment until it is `finished` (fails on `failed`).
3. Smoke test against `https://autocare.mesorablocks.online`. `curl` checks the TLS certificate and hostname, so Traefik's self-signed default certificate fails the job. It also checks that `/api/health` returns `status: ok` and `db: ok`, that `/` and `/docs` load, and that the seeded vehicle catalogue is non-empty.

Run it again by hand from Actions → Deploy staging → Run workflow.

### Production deploy

1. Release `staging` → `main` through a PR (1 review plus the `branch-policy` check).
2. Tag the merge commit on `main`: `git switch main && git pull && git tag -a v0.2.0 -m "Final demo" && git push origin v0.2.0`.
3. `deploy-prod.yml` waits for a reviewer to approve the `production` environment (Actions → the run → Review deployments).
4. The job then:
   - checks that the tag is the tip of `main`, since Coolify deploys the branch tip
   - redeploys `autocare-production` and waits for the build
   - runs the same HTTPS smoke test as staging against <https://autocare-prod.mesorablocks.online>

Production keeps its own data volume (`2gaslxb1pkmftxe8b7cy03jc_autocare-data`, separate from staging's) and its own `SECRET_KEY`, with `APP_ENV=production` and `DEMO_MODE=true` (D-007). The job uses `COOLIFY_PROD_TOKEN` from the `production` environment when that secret is set, and otherwise falls back to `COOLIFY_TOKEN`. Coolify tokens cover the whole team, not one app, so a separate token only buys separate revocation.

### One-time Coolify setup (staging)

Done on 2026-12-03. Kept here so the setup can be rebuilt.


1. **Projects → New → Environment `staging` → New resource → Public/Private GitHub repo** `ASU-MICS-2028/se-company-b-capstone`.
2. **Build pack:** Docker Compose. **Compose file:** `/docker-compose.yml`. **Branch:** `staging`.
3. **Domain:** set it on the `web` service, port 80 (`https://autocare.mesorablocks.online`). Coolify issues the Let's Encrypt certificate.
4. **Environment variables:**
   - `SECRET_KEY`: a long random string, `python -c "import secrets; print(secrets.token_urlsafe(48))"`. Required: the API refuses to start in staging without it.
   - `APP_ENV`: `staging` (default)
   - `DEMO_MODE`: `true` (default)
   - `USSD_GATEWAY_SECRET`: the AutoCare app's secret in the shared USSD gateway. Empty = `/api/v1/ussd` answers 503 `ussd_disabled`.
   - `TOOLKIT_APP_ID`, `TOOLKIT_APP_SECRET`: this environment's app in the shared toolkit (kit.mesorablocks.online), used for SMS and car photos. Production uses its own toolkit app, never staging's (R-14). Empty = SMS skipped, photos off.
   - `docker-compose.yml` must list every variable the API reads: Coolify only passes the ones named there.
5. **Deploy.** Coolify's *Auto deploy* needs a webhook or GitHub App, and this app has neither, so `deploy-staging.yml` triggers deploys instead. Create an API token with *deploy* permission (Keys & Tokens) and store it as the `COOLIFY_TOKEN` repo secret.

### Releasing to staging

`dev` → PR into `staging` (needs 1 review and the `branch-policy` check) → merge → `deploy-staging.yml` redeploys and smoke-tests. Check by hand: <https://autocare.mesorablocks.online/api/health> returns `{"status":"ok",...,"db":"ok"}`, and Swagger is at `/docs`.

### Run the same stack locally

```bash
SECRET_KEY=local docker compose up --build
docker compose exec web wget -qO- http://127.0.0.1/api/health
```

Add `ports: ["8080:80"]` under `web` in a local override if you want it in the browser. The committed file only uses `expose`, so Coolify's proxy owns the ports.
