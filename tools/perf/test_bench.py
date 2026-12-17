import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import bench  # noqa: E402


def test_percentile_nearest_rank():
    values = list(range(1, 101))  # 1..100
    assert bench.percentile(values, 50) == 50
    assert bench.percentile(values, 95) == 95
    assert bench.percentile(values, 99) == 99
    assert bench.percentile([7], 95) == 7
    assert bench.percentile([], 95) is None


def test_nginx_line_parsing_filters_and_maps():
    lines = [
        # this tool, sequential search
        '10.0.1.5 - - [15/Dec/2026:10:00:01 +0000] "GET /api/v1/mechanics/search HTTP/1.1" 200 812 '
        '"nfr01-bench/r1/sequential" 0.042',
        # Coolify prefixes each line with a timestamp; still parsed
        "2026-12-15T10:00:02.1Z 10.0.1.5 - - [15/Dec/2026:10:00:02 +0000] "
        '"GET /api/v1/vehicles/2/reminders HTTP/1.1" 200 400 "nfr01-bench/r1/concurrent" 0.130',
        # error response counts as an error
        '10.0.1.5 - - [15/Dec/2026:10:00:03 +0000] "GET /api/health HTTP/1.1" 502 150 '
        '"nfr01-bench/r1/concurrent" 0.001',
        # login line: ignored (not a measured endpoint)
        '10.0.1.5 - - [15/Dec/2026:10:00:00 +0000] "POST /api/v1/auth/login HTTP/1.1" 200 300 '
        '"nfr01-bench/r1/login" 0.300',
        # another run and ordinary traffic: ignored
        '10.0.1.5 - - [15/Dec/2026:10:00:04 +0000] "GET /api/health HTTP/1.1" 200 40 '
        '"nfr01-bench/r2/sequential" 0.002',
        '10.0.1.5 - - [15/Dec/2026:10:00:05 +0000] "GET /api/health HTTP/1.1" 200 40 '
        '"Mozilla/5.0" 0.002',
    ]
    s = bench.load_nginx(lines, run_id="r1")
    assert s[("sequential", "search")] == [(42.0, True)]
    assert s[("concurrent", "reminder")] == [(130.0, True)]
    assert s[("concurrent", "health")] == [(1.0, False)]
    assert len(s) == 3


def test_table_counts_errors_as_not_fast():
    samples = {
        ("sequential", "search"): [(100.0, True), (200.0, True), (50.0, False), (600.0, True)]
    }
    row = bench.table(samples)[2]
    cells = [c.strip() for c in row.strip("|").split("|")]
    assert cells[:4] == ["sequential", "search", "4", "1 (25.0%)"]
    assert cells[4] == "200"  # p50 of the three successful times
    assert cells[-1] == "50.0%"  # 2 of 4 requests were OK and under 500 ms
