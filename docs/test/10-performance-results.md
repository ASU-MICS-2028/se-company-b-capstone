# Response-time results: `v0.2.0` on staging (#192, NFR-01)

**Run:** `20261216T163829Z`, Wed 16 Dec 2026, 16:38:30 to 16:44:22 UTC · **Build:** `v0.2.0` · **Environment:** staging, https://autocare.mesorablocks.online · **Client:** Isaac's laptop, on a home connection · **Tool:** [`tools/perf/bench.py`](../../tools/perf/README.md) with its default settings

## Result

**NFR-01 is met.** On the server side, **99.8%** of the 922 responses took under 500 ms, against a target of at least 95%. For the reminder and search endpoints alone it was 99.7% (613 of 615), with a p95 of 110 ms. Every endpoint, in both phases, had a p95 of 128 ms or less. Every response was `200`.

| Scope | n | p95 ms | Under 500 ms | Target | Verdict |
|---|---|---|---|---|---|
| reminder and search | 615 | 110 | **99.7%** | at least 95% under 500 ms | Met |
| all three endpoints | 922 | 96 | **99.8%** | at least 95% under 500 ms | Met |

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

Eugene provided the web container's access log for the run window. It has 923 lines with this run's user agent: the 922 requests plus the one login. The log isn't committed, because it can hold other visitors' IP addresses.

```
python tools/perf/bench.py nginx staging-web-access-20261216T163829Z.log --run-id 20261216T163829Z
```

| Phase | Endpoint | n | Errors | p50 ms | p95 ms | p99 ms | Max ms | Under 500 ms |
|---|---|---|---|---|---|---|---|---|
| sequential | health | 100 | 0 (0.0%) | 6 | 19 | 38 | 157 | 100.0% |
| sequential | reminder | 100 | 0 (0.0%) | 22 | 54 | 83 | 1199 | 99.0% |
| sequential | search | 100 | 0 (0.0%) | 19 | 77 | 229 | 1675 | 99.0% |
| concurrent | health | 207 | 0 (0.0%) | 12 | 67 | 90 | 130 | 100.0% |
| concurrent | reminder | 208 | 0 (0.0%) | 39 | 128 | 186 | 199 | 100.0% |
| concurrent | search | 207 | 0 (0.0%) | 28 | 107 | 158 | 160 | 100.0% |

Only two responses took 500 ms or more, both in the sequential phase, and the calls after each were fast again:
- the **first** reminder call, at 16:40:04 UTC: 1,199 ms, likely a cold start for that query;
- one search call in the middle of its run, at 16:42:54 UTC: 1,675 ms.

With 10 clients, times went up (reminder p95 54 → 128 ms) but stayed well under the target, and the slowest response was 199 ms.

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
