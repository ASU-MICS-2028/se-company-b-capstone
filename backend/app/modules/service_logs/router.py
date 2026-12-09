"""Service history and odometer readings for an owned vehicle."""

from fastapi import APIRouter, status

from app.core.db import DbSession
from app.core.errors import ERRORS
from app.core.pagination import Page, Paging
from app.modules.auth.deps import CurrentUser
from app.modules.service_logs import service
from app.modules.service_logs.schemas import OdometerIn, OdometerOut, ServiceLogIn, ServiceLogOut
from app.modules.vehicles import service as vehicles

router = APIRouter(prefix="/vehicles/{vehicle_id}", tags=["service logs"], responses=ERRORS)


@router.get("/service-logs")
def list_service_logs(
    vehicle_id: int, user: CurrentUser, db: DbSession, page: Paging
) -> Page[ServiceLogOut]:
    """History, newest first (service_date desc, then id desc)."""
    vehicles.get(db, user.id, vehicle_id)
    return service.service_history(db, vehicle_id, page)


@router.post("/service-logs", status_code=status.HTTP_201_CREATED)
def create_service_log(
    vehicle_id: int, body: ServiceLogIn, user: CurrentUser, db: DbSession
) -> list[ServiceLogOut]:
    """US-04. One row per service key. Flag unusual mileage and reject future dates."""
    service.begin_write(db)
    vehicles.get(db, user.id, vehicle_id)
    return service.log_service(db, vehicle_id, body)


@router.get("/odometer-readings")
def list_odometer_readings(
    vehicle_id: int, user: CurrentUser, db: DbSession, page: Paging
) -> Page[OdometerOut]:
    vehicles.get(db, user.id, vehicle_id)
    return service.odometer_history(db, vehicle_id, page)


@router.post("/odometer-readings", status_code=status.HTTP_201_CREATED)
def create_odometer_reading(
    vehicle_id: int, body: OdometerIn, user: CurrentUser, db: DbSession
) -> OdometerOut:
    """Ask for confirmation of lower mileage and unusual jumps. Reject future timestamps."""
    service.begin_write(db)
    vehicles.get(db, user.id, vehicle_id)
    return service.log_reading(db, vehicle_id, body)
