from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.modules.service_logs.models import OdometerReading, ServiceLog


def service_history(
    db: Session, vehicle_id: int, offset: int, limit: int
) -> tuple[list[ServiceLog], int]:
    query = select(ServiceLog).where(ServiceLog.vehicle_id == vehicle_id)
    total = db.scalar(select(func.count()).select_from(query.subquery()))
    rows = db.scalars(
        query.order_by(ServiceLog.service_date.desc(), ServiceLog.id.desc())
        .offset(offset)
        .limit(limit)
    )
    return list(rows), total


def odometer_history(
    db: Session, vehicle_id: int, offset: int, limit: int
) -> tuple[list[OdometerReading], int]:
    query = select(OdometerReading).where(OdometerReading.vehicle_id == vehicle_id)
    total = db.scalar(select(func.count()).select_from(query.subquery()))
    rows = db.scalars(
        query.order_by(OdometerReading.read_at.desc(), OdometerReading.id.desc())
        .offset(offset)
        .limit(limit)
    )
    return list(rows), total
