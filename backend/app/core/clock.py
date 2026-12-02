"""The current time as a dependency (ADR-005, Dependency Injection).

def route(now: Now): ...

Tests freeze it with ``app.dependency_overrides[clock.now] = lambda: FIXED`` (for example
the seed's ``seed_reference_time``), so time-dependent rules such as the 24 h availability
freshness give the same answer on every run. Always timezone-aware UTC.
"""

from datetime import UTC, datetime
from typing import Annotated

from fastapi import Depends


def now() -> datetime:
    return datetime.now(UTC)


Now = Annotated[datetime, Depends(now)]
