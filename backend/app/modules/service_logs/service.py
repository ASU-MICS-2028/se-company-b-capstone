"""Service-log and odometer rules, shared with the other modules."""

from datetime import UTC, datetime
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import ApiError
from app.core.pagination import Page, PageParams
from app.modules.service_logs import repository
from app.modules.service_logs.models import OdometerReading, ServiceLog
from app.modules.service_logs.schemas import OdometerIn, OdometerOut, ServiceLogIn, ServiceLogOut


def record_reading(
    db: Session, vehicle_id: int, km: Decimal | int, read_at: datetime | None = None
) -> OdometerReading:
    reading = OdometerReading(
        vehicle_id=vehicle_id, odometer_km=km, read_at=read_at or datetime.now(UTC)
    )
    db.add(reading)
    return reading


def latest_reading(db: Session, vehicle_id: int) -> OdometerReading | None:
    return db.scalar(
        select(OdometerReading)
        .where(OdometerReading.vehicle_id == vehicle_id)
        .order_by(OdometerReading.read_at.desc(), OdometerReading.id.desc())
        .limit(1)
    )


def begin_write(db: Session) -> None:
    """Serialize SQLite writers before reading the mileage used to validate a write."""
    db.connection().exec_driver_sql("BEGIN IMMEDIATE")


def service_history(db: Session, vehicle_id: int, page: PageParams) -> Page[ServiceLogOut]:
    rows, total = repository.service_history(
        db, vehicle_id, (page.page - 1) * page.page_size, page.page_size
    )
    items = [ServiceLogOut.model_validate(row) for row in rows]
    return Page(items=items, page=page.page, page_size=page.page_size, total=total)


def odometer_history(db: Session, vehicle_id: int, page: PageParams) -> Page[OdometerOut]:
    rows, total = repository.odometer_history(
        db, vehicle_id, (page.page - 1) * page.page_size, page.page_size
    )
    items = [OdometerOut.model_validate(row) for row in rows]
    return Page(items=items, page=page.page, page_size=page.page_size, total=total)


def _validate_mileage(db: Session, vehicle_id: int, km: int) -> None:
    latest = latest_reading(db, vehicle_id)
    if latest is not None and km < latest.odometer_km:
        raise ApiError(
            409,
            "odometer_lower_than_latest",
            "Mileage is lower than the latest reading. Correct it and try again.",
            {"latest_odometer_km": float(latest.odometer_km)},
        )


def log_service(db: Session, vehicle_id: int, body: ServiceLogIn) -> list[ServiceLogOut]:
    now = datetime.now(UTC)  # Africa/Accra uses UTC year-round.
    if body.service_date > now.date():
        raise ApiError(400, "future_date", "Service date cannot be in the future")
    if body.minder_reset_on is not None and body.minder_reset_on > now.date():
        raise ApiError(400, "future_date", "Minder reset date cannot be in the future")

    if body.odometer_km is not None:
        _validate_mileage(db, vehicle_id, body.odometer_km)
        record_reading(db, vehicle_id, body.odometer_km, now)

    fields = body.model_dump(exclude={"service_keys"})
    rows = [
        ServiceLog(vehicle_id=vehicle_id, service_key=key, **fields) for key in body.service_keys
    ]
    db.add_all(rows)
    db.flush()
    items = [ServiceLogOut.model_validate(row) for row in rows]
    db.commit()
    return items


def log_reading(db: Session, vehicle_id: int, body: OdometerIn) -> OdometerOut:
    now = datetime.now(UTC)
    read_at = body.read_at or now
    if read_at > now:
        raise ApiError(400, "future_reading", "Odometer reading cannot be in the future")

    _validate_mileage(db, vehicle_id, body.odometer_km)
    row = record_reading(db, vehicle_id, body.odometer_km, read_at)
    db.flush()
    reading = OdometerOut.model_validate(row)
    db.commit()
    return reading
