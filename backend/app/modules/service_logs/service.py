"""Service-log and odometer rules, shared with the other modules."""

from datetime import UTC, datetime, time
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core import clock
from app.core.errors import ApiError
from app.core.pagination import Page, PageParams
from app.modules.service_logs import repository
from app.modules.service_logs.models import ConfirmedOdometerDecrease, OdometerReading, ServiceLog
from app.modules.service_logs.schemas import OdometerIn, OdometerOut, ServiceLogIn, ServiceLogOut


def record_reading(
    db: Session, vehicle_id: int, km: Decimal | int, read_at: datetime | None = None
) -> OdometerReading:
    reading = OdometerReading(
        vehicle_id=vehicle_id, odometer_km=km, read_at=read_at or datetime.now(UTC)
    )
    db.add(reading)
    return reading


def latest_reading(
    db: Session, vehicle_id: int, *, on_or_before: datetime | None = None
) -> OdometerReading | None:
    query = select(OdometerReading).where(OdometerReading.vehicle_id == vehicle_id)
    if on_or_before is not None:
        query = query.where(OdometerReading.read_at <= on_or_before)
    return db.scalar(
        query.order_by(OdometerReading.read_at.desc(), OdometerReading.id.desc()).limit(1)
    )


def next_reading_after(db: Session, vehicle_id: int, after: datetime) -> OdometerReading | None:
    """The earliest reading strictly after `after`: the one a backdated reading must not pass."""
    return db.scalar(
        select(OdometerReading)
        .where(OdometerReading.vehicle_id == vehicle_id, OdometerReading.read_at > after)
        .order_by(OdometerReading.read_at.asc(), OdometerReading.id.asc())
        .limit(1)
    )


def confirmed_decreases(db: Session, vehicle_id: int) -> list[OdometerReading]:
    """Return the confirmed decreases used by the reminder engine."""
    return list(
        db.scalars(
            select(OdometerReading)
            .join(ConfirmedOdometerDecrease)
            .where(OdometerReading.vehicle_id == vehicle_id)
            .order_by(OdometerReading.read_at.desc(), OdometerReading.id.desc())
        )
    )


def begin_write(db: Session) -> None:
    """Serialize SQLite writers before reading the mileage used to validate a write."""
    db.connection().exec_driver_sql("BEGIN IMMEDIATE")


def service_history(db: Session, vehicle_id: int, page: PageParams) -> Page[ServiceLogOut]:
    rows, total = repository.service_history(
        db, vehicle_id, (page.page - 1) * page.page_size, page.page_size
    )
    items = [ServiceLogOut.model_validate(row, from_attributes=True) for row in rows]
    return Page(items=items, page=page.page, page_size=page.page_size, total=total)


def odometer_history(db: Session, vehicle_id: int, page: PageParams) -> Page[OdometerOut]:
    rows, total = repository.odometer_history(
        db, vehicle_id, (page.page - 1) * page.page_size, page.page_size
    )
    items = [OdometerOut.model_validate(row, from_attributes=True) for row in rows]
    return Page(items=items, page=page.page, page_size=page.page_size, total=total)


def _record_checked_reading(
    db: Session,
    vehicle_id: int,
    body: ServiceLogIn | OdometerIn,
    km: int,
    read_at: datetime,
    *,
    compare_through: datetime,
) -> OdometerReading:
    previous = latest_reading(db, vehicle_id, on_or_before=compare_through)
    decreased = False
    if previous is not None:
        change = km - previous.odometer_km
        decreased = change < 0
        days = max(1, (read_at.date() - previous.read_at.date()).days)
        details = {"latest_odometer_km": float(previous.odometer_km)}
        if decreased and not body.confirm_lower:
            raise ApiError(
                409,
                "odometer_lower_than_latest",
                "This mileage is lower than the previous reading. Is it correct?",
                details,
            )
        if change > 1000 * days and not body.confirm_jump:
            raise ApiError(
                409,
                "odometer_jump_unusual",
                "This mileage is much higher than the previous reading. Is it correct?",
                details,
            )

    # #144: a backdated reading higher than a later one is almost always a typo (D-002, D-006).
    later = next_reading_after(db, vehicle_id, compare_through)
    if later is not None and km > later.odometer_km and not body.confirm_jump:
        raise ApiError(
            409,
            "odometer_higher_than_later",
            "This mileage is higher than a later reading. Is it correct?",
            {"later_odometer_km": float(later.odometer_km)},
        )

    reading = record_reading(db, vehicle_id, km, read_at)
    if decreased:
        db.flush()
        db.add(ConfirmedOdometerDecrease(reading_id=reading.id))
    return reading


def log_service(
    db: Session,
    vehicle_id: int,
    body: ServiceLogIn,
    *,
    now: datetime | None = None,
    commit: bool = True,
) -> list[ServiceLogOut]:
    now = now or clock.now()
    if body.service_date > now.date():
        raise ApiError(400, "future_date", "Service date cannot be in the future")
    if body.minder_reset_on is not None and body.minder_reset_on > now.date():
        raise ApiError(400, "future_date", "Minder reset date cannot be in the future")

    if body.odometer_km is not None:
        # Africa/Accra uses UTC year-round. Only backdated services lack a current timestamp.
        read_at = now
        compare_through = now
        if body.service_date < now.date():
            read_at = datetime.combine(body.service_date, time.min, UTC)
            compare_through = datetime.combine(body.service_date, time.max, UTC)
        _record_checked_reading(
            db, vehicle_id, body, body.odometer_km, read_at, compare_through=compare_through
        )

    fields = body.model_dump(exclude={"service_keys", "confirm_lower", "confirm_jump"})
    rows = [
        ServiceLog(vehicle_id=vehicle_id, service_key=key, **fields) for key in body.service_keys
    ]
    db.add_all(rows)
    db.flush()
    items = [ServiceLogOut.model_validate(row, from_attributes=True) for row in rows]
    if commit:
        db.commit()
    return items


def log_reading(db: Session, vehicle_id: int, body: OdometerIn) -> OdometerOut:
    now = clock.now()
    read_at = body.read_at or now
    read_at = read_at.astimezone(UTC) if read_at.tzinfo else read_at.replace(tzinfo=UTC)
    if read_at > now:
        raise ApiError(400, "future_reading", "Odometer reading cannot be in the future")

    row = _record_checked_reading(
        db, vehicle_id, body, body.odometer_km, read_at, compare_through=read_at
    )
    db.flush()
    reading = OdometerOut.model_validate(row, from_attributes=True)
    db.commit()
    return reading
