import logging
from collections.abc import Iterator
from datetime import UTC, datetime
from typing import Annotated

from fastapi import Depends
from sqlalchemy import DateTime, Engine, TypeDecorator, create_engine, event, inspect
from sqlalchemy import Enum as SAEnum
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.core.config import get_settings

log = logging.getLogger(__name__)


class Base(DeclarativeBase):
    pass


@event.listens_for(Engine, "connect")
def _sqlite_foreign_keys(dbapi_conn, _record):
    """SQLite ignores foreign keys unless enabled per connection (ADR-003)."""
    if type(dbapi_conn).__module__.startswith("sqlite3"):
        dbapi_conn.execute("PRAGMA foreign_keys=ON")


engine = create_engine(
    get_settings().database_url,
    connect_args={"check_same_thread": False},  # SQLite + FastAPI threadpool
)
SessionLocal = sessionmaker(bind=engine, autoflush=False)


def get_db() -> Iterator[Session]:
    """FastAPI dependency: one session per request."""
    with SessionLocal() as session:
        yield session


DbSession = Annotated[Session, Depends(get_db)]


def create_all(bind: Engine = engine) -> None:
    """Create every module's tables. Imports the models so they register on Base."""
    import app.models  # noqa: F401

    Base.metadata.create_all(bind)
    _add_missing_columns(bind)


def _add_missing_columns(bind: Engine) -> None:
    """Add new nullable columns to tables that already exist.

    create_all() only creates missing tables, and the hosted SQLite file lives on a volume
    that survives redeploys (docs/devops.md). Until we adopt real migrations (ADR-003), new
    columns must be nullable without a server default, and this adds them on start.
    Anything else (renames, type or constraint changes) still needs a manual step.
    """
    existing = inspect(bind)
    with bind.begin() as conn:
        for table in Base.metadata.sorted_tables:
            if not existing.has_table(table.name):
                continue
            have = {c["name"] for c in existing.get_columns(table.name)}
            for col in table.columns:
                if col.name in have:
                    continue
                if not col.nullable or col.primary_key:
                    log.warning("%s.%s is new and NOT NULL; add it by hand", table.name, col.name)
                    continue
                ddl = col.type.compile(dialect=bind.dialect)
                conn.exec_driver_sql(f'ALTER TABLE "{table.name}" ADD COLUMN "{col.name}" {ddl}')


def choice(name: str, *values: str) -> SAEnum:
    """String column limited to `values` by a CHECK constraint (portable, no native enum)."""
    return SAEnum(*values, name=name, native_enum=False, create_constraint=True, length=40)


class UTCDateTime(TypeDecorator):
    """Timezone-aware UTC datetimes on SQLite, which drops offsets (ADR-003).

    Writes: aware datetimes are converted to UTC; naive ones are rejected.
    Reads: UTC is re-attached, so comparisons with datetime.now(UTC) work.
    """

    impl = DateTime
    cache_ok = True

    def process_bind_param(self, value: datetime | None, dialect):
        if value is None:
            return None
        if value.tzinfo is None:
            raise ValueError("naive datetime; pass a timezone-aware value (UTC)")
        return value.astimezone(UTC).replace(tzinfo=None)

    def process_result_value(self, value: datetime | None, dialect):
        return value.replace(tzinfo=UTC) if value is not None else None
