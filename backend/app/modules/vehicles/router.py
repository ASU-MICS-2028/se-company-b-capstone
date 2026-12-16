"""Vehicle catalogue and a driver's vehicles (US-02, #50)."""

from fastapi import APIRouter, Request, Response, status
from fastapi.concurrency import run_in_threadpool

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.core.pagination import Page, Paging
from app.modules.auth.deps import CurrentUser
from app.modules.vehicles import service
from app.modules.vehicles.schemas import VehicleIn, VehicleModelOut, VehicleOut, VehiclePatch

router = APIRouter(tags=["vehicles"], responses=ERRORS)


@router.get("/vehicle-models")
def list_vehicle_models(
    db: DbSession, make: str | None = None, model: str | None = None
) -> list[VehicleModelOut]:
    """Catalogue for the register-vehicle picker. Small, so not paginated."""
    return service.list_models(db, make, model)


@router.get("/vehicles")
def list_vehicles(user: CurrentUser, db: DbSession, page: Paging) -> Page[VehicleOut]:
    """The caller's own vehicles only (AC-02). Empty garage = `items: []`."""
    return service.list_for_owner(db, user.id, page)


@router.post("/vehicles", status_code=status.HTTP_201_CREATED)
def create_vehicle(body: VehicleIn, user: CurrentUser, db: DbSession) -> VehicleOut:
    """US-02. Matches the catalogue (or stores a manual car) and records the first odometer
    reading. `reminder_support: limited` => tell the driver reminders may be limited.
    400 `unknown_catalogue_id` / `catalogue_mismatch`; 422 negative or missing odometer."""
    return service.create(db, user.id, body)


@router.get("/vehicles/{vehicle_id}")
def get_vehicle(vehicle_id: int, user: CurrentUser, db: DbSession) -> VehicleOut:
    """404 if missing *or* owned by someone else (no existence leak)."""
    return service.to_out(db, service.get(db, user.id, vehicle_id))


@router.patch("/vehicles/{vehicle_id}")
def update_vehicle(
    vehicle_id: int, body: VehiclePatch, user: CurrentUser, db: DbSession
) -> VehicleOut:
    return service.update(db, user.id, vehicle_id, body)


@router.delete("/vehicles/{vehicle_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_vehicle(vehicle_id: int, user: CurrentUser, db: DbSession) -> Response:
    service.delete(db, user.id, vehicle_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.put("/vehicles/{vehicle_id}/photo")
async def upload_photo(
    vehicle_id: int, request: Request, user: CurrentUser, db: DbSession, now: Now
) -> VehicleOut:
    """US-02, US-19. The request body is the image itself (JPEG, PNG or WebP, up to 5 MB),
    checked by its content, not its Content-Type. Replaces any earlier photo.
    413 `photo_too_large`; 415 `unsupported_photo`; 503 `storage_unavailable`."""
    length = request.headers.get("content-length") or "0"
    if not length.isdigit():
        raise ApiError(400, "invalid_content_length", "Content-Length must be a number")
    if int(length) > service.MAX_PHOTO_BYTES:
        raise ApiError(413, "photo_too_large", "Photos can be up to 5 MB")
    data = await request.body()
    return await run_in_threadpool(service.set_photo, db, user.id, vehicle_id, data, now)


@router.get(
    "/vehicles/{vehicle_id}/photo",
    response_class=Response,
    responses={200: {"content": {"image/jpeg": {}, "image/png": {}, "image/webp": {}}}},
)
def get_photo(vehicle_id: int, user: CurrentUser, db: DbSession) -> Response:
    """The car's photo, for its owner only. Cache it until `photo_updated_at` changes."""
    data, ctype = service.get_photo(db, user.id, vehicle_id)
    return Response(data, media_type=ctype, headers={"Cache-Control": "private, max-age=86400"})


@router.delete("/vehicles/{vehicle_id}/photo")
def delete_photo(vehicle_id: int, user: CurrentUser, db: DbSession) -> VehicleOut:
    """Back to the illustration (US-19)."""
    return service.delete_photo(db, user.id, vehicle_id)
