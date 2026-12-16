# Response-time results: `v0.2.0` on staging (#192, NFR-01)

**Run:** `20261216T163829Z`, Wed 16 Dec 2026, 16:38:30 to 16:44:22 UTC · **Build:** `v0.2.0` · **Environment:** staging, https://autocare.mesorablocks.online · **Client:** Isaac's laptop, on a home connection · **Tool:** [`tools/perf/bench.py`](../../tools/perf/README.md) with its default settings

## Result

**Server side (the NFR-01 measure):** _pending the web container's nginx access log for the run window._

**Client side:** 922 requests, **no errors**. These times include the network and a new TLS connection per request, so they aren't the NFR-01 measure (see "Why the server-side figure decides" below).

## Method

As in the [test plan](03-test-plan-outline.md) (NFR-01): for each endpoint, 100 sequential calls, then 10 concurrent clients for 60 s, with the bench tool's defaults (0.5 s pause per client between calls, 5 s gap between the phases, 10 s timeout). The concurrent phase stays under about 20 requests a second. Staging is shared and production runs on the same server, so the load was kept light and run once.

| Endpoint | Request |
|---|---|
| health | `GET /api/health` |
| reminder | `GET /api/v1/vehicles/{id}/reminders` for the probe driver's demo car |
| search | brake service in Osu, within 10 km |

The probe driver account (D-008) signs in once at the start. Login calls aren't counted.

## Server side (nginx `$request_time`)

_Pending._ Command, once the log is in:

```
python tools/perf/bench.py nginx web-access.log --run-id 20261216T163829Z
```

## Client side

```
python tools/perf/bench.py summary tools/perf/runs/bench-v0.2.0.csv
```

| Phase | Endpoint | n | Errors | p50 ms | p95 ms | p99 ms | Max ms | Under 500 ms |
|---|---|---|---|---|---|---|---|---|
| sequential | health | 100 | 0 (0.0%) | 373 | 619 | 886 | 921 | 88.0% |
| sequential | reminder | 100 | 0 (0.0%) | 396 | 850 | 1390 | 2630 | 87.0% |
| sequential | search | 100 | 0 (0.0%) | 402 | 848 | 1858 | 2168 | 86.0% |
| concurrent | health | 207 | 0 (0.0%) | 392 | 837 | 1146 | 1365 | 88.9% |
| concurrent | reminder | 208 | 0 (0.0%) | 424 | 941 | 1426 | 2831 | 77.4% |
| concurrent | search | 207 | 0 (0.0%) | 411 | 885 | 1248 | 1738 | 81.6% |

Raw data: [`bench-v0.2.0.csv`](../../tools/perf/runs/bench-v0.2.0.csv), one row per request.

## Why the server-side figure decides

The health check does almost no work, yet its fastest client-side answer took 340 ms (10th percentile 357 ms). That floor is the round trip from the laptop to the server plus a new TLS handshake for every request. It's the same for every endpoint, so client-side times mostly measure the home connection. A phone on mobile data would see a different floor again.

NFR-01 is about the API, so the verdict uses nginx's `$request_time`. It starts when nginx reads the first bytes of the request and ends when it sends the last byte of the response.

## Limits

- `$request_time` includes the hop from Coolify's proxy (Traefik), which runs on the same server. It isn't the API's time alone: `$upstream_response_time` isn't in the log format.
- One run, from one client, at one time of day, with the demo data. Under 1,000 requests in total.
- Staging shares its server with production, so other traffic during the window may add to the times.
