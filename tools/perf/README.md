# NFR-01 response-time measurement (#192)

Measures NFR-01: 95% of API responses under 500 ms with the demo data, under stated test conditions. The method is in the [test plan](../../docs/test/03-test-plan-outline.md): 100 sequential calls, then 10 concurrent clients for 60 s. Python 3.11+, standard library only.

`bench.py` has three subcommands:

- `run` sends the load and writes one CSV row per request. It runs:
  - 100 sequential calls each to `health`, `reminder` (the probe driver's car) and `search` (brake service, Osu, 10 km)
  - then 10 concurrent clients for 60 s, each cycling through the three endpoints

  Every request's user agent is `nfr01-bench/<run-id>/<phase>`, so its lines can be found in the server's access log.
- `summary` prints the **client-side** table from a run CSV. These times include the network and a new TLS connection per request.
- `nginx` prints the **server-side** table from the web container's nginx access log. The `no_query` format in `web/nginx.conf` ends with `$request_time`. Only `nfr01-bench` lines are used. Login calls are left out.

Both tables give n, errors, p50, p95, p99, max and the share of all requests that succeeded in under 500 ms (an error never counts as fast). Percentiles use the nearest-rank method.

## Run

```bash
# 1. The load (about 5 minutes). Password from the environment, never on the command line.
PROBE_PASSWORD=... python3 tools/perf/bench.py run --base-url https://<staging> --build v0.2.0 \
  --email probe@example.com --vehicle-id <id> --out tools/perf/runs/bench-v0.2.0.csv

# 2. Server-side times: the web container's log for the run window (from Coolify, or
#    `docker logs <web container> --since ... --until ...` on the server)
python3 tools/perf/bench.py nginx web-access.log --run-id <run-id printed by step 1>

# 3. Client-side times again, if needed
python3 tools/perf/bench.py summary tools/perf/runs/bench-v0.2.0.csv
```

Tests: `python3 -m pytest tools/perf -q`.

## Keep the load light

Staging is shared, and production runs on the same server. By default each client waits 0.5 s between calls, so the concurrent phase stays under about 20 requests a second, and the whole run is under about 1,500 requests. Say in the report if you change `--pause`, `--clients` or `--seconds`. Run it once, at a quiet time, and tell the team before you start.

## Limits to state in the report

- `$request_time` runs from nginx reading the first bytes of the request to sending the last byte of the response. It includes the hop from Coolify's proxy, which is on the same server, but not the client's network. It isn't the API's time alone: `$upstream_response_time` isn't in the log format.
- The tool runs on one machine. Client-side times show the network from that machine, not from a driver's phone.
- Use a prepared test account (D-008), the same as the availability probe.
