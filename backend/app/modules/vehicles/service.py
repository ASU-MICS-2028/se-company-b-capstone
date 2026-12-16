"""Register and manage a driver's vehicles (US-02, #50)."""

from datetime import datetime
from uuid import uuid4

from sqlalchemy.orm import Session

from app.core import toolkit
from app.core.errors import ApiError
from app.core.pagination import Page, PageParams
from app.modules.reminders import service as reminders
from app.modules.service_logs import service as odometer
from app.modules.vehicles import repository
from app.modules.vehicles.models import Vehicle, VehicleModel
from app.modules.vehicles.schemas import VehicleIn, VehicleModelOut, VehicleOut, VehiclePatch

# Columns that can't be null: an explicit null in a PATCH means "leave unchanged".
REQUIRED_ON_PATCH = {"body_style", "source_market", "driving_condition", "handbook_confirmed"}


def list_models(db: Session, make: str | None, model: str | None) -> list[VehicleModelOut]:
    return [
        VehicleModelOut.model_validate(m, from_attributes=True)
        for m in repository.list_models(db, make, model)
    ]


def _resolve_catalogue(db: Session, body: VehicleIn) -> VehicleModel | None:
    """Explicit catalogue_id must exist and fit the car; otherwise auto-match or go manual."""
    if body.catalogue_id:
        row = repository.get_model(db, body.catalogue_id)
        if row is None:
            raise ApiError(400, "unknown_catalogue_id", f"No catalogue entry {body.catalogue_id}")
        fits = (
            row.make.lower() == body.make.lower()
            and row.model.lower() == body.model.lower()
            and row.year_from <= body.model_year <= row.year_to
            and body.powertrain in row.powertrains
        )
        if not fits:
            raise ApiError(
                400,
                "catalogue_mismatch",
                f"{body.catalogue_id} doesn't cover a {body.model_year} {body.make} "
                f"{body.model} ({body.powertrain})",
            )
        return row
    matches = repository.find_catalogue_match(db, body.make, body.model, body.model_year)
    return next((m for m in matches if body.powertrain in m.powertrains), None)


def to_out(db: Session, v: Vehicle) -> VehicleOut:
    latest = odometer.latest_reading(db, v.id)
    # Ask the reminders module (ADR-001), so registration and GET /reminders always agree.
    supported = bool(reminders.applicable_rules(db, v))
    return VehicleOut(
        **{f: getattr(v, f) for f in VehicleOut.model_fields if hasattr(v, f)},
        reminder_support="supported" if supported else "limited",
        latest_odometer_km=latest.odometer_km if latest else None,
        latest_odometer_at=latest.read_at if latest else None,
    )


def create(db: Session, owner_id: int, body: VehicleIn) -> VehicleOut:
    row = _resolve_catalogue(db, body)
    v = Vehicle(
        owner_id=owner_id,
        catalogue_id=row.catalogue_id if row else None,
        # Use the catalogue's spelling for matched cars so later rule lookups are exact.
        make=row.make if row else body.make,
        model=row.model if row else body.model,
        **body.model_dump(exclude={"catalogue_id", "make", "model", "odometer_km"}),
    )
    db.add(v)
    db.flush()
    odometer.record_reading(db, v.id, body.odometer_km)
    db.commit()
    return to_out(db, v)


def list_for_owner(db: Session, owner_id: int, page: PageParams) -> Page[VehicleOut]:
    rows, total = repository.list_for_owner(
        db, owner_id, (page.page - 1) * page.page_size, page.page_size
    )
    items = [to_out(db, v) for v in rows]
    return Page(items=items, page=page.page, page_size=page.page_size, total=total)


def get(db: Session, owner_id: int, vehicle_id: int) -> Vehicle:
    """Someone else's vehicle is a 404, not a 403, so IDs don't leak (AC-02)."""
    v = repository.get_owned(db, owner_id, vehicle_id)
    if v is None:
        raise ApiError(404, "not_found", "Vehicle not found")
    return v


def update(db: Session, owner_id: int, vehicle_id: int, body: VehiclePatch) -> VehicleOut:
    v = get(db, owner_id, vehicle_id)
    for field, value in body.model_dump(exclude_unset=True).items():
        if value is None and field in REQUIRED_ON_PATCH:
            continue
        setattr(v, field, value)
    db.commit()
    return to_out(db, v)


def delete(db: Session, owner_id: int, vehicle_id: int) -> None:
    v = get(db, owner_id, vehicle_id)
    photo = v.photo_key
    db.delete(v)  # readings, logs, snoozes cascade (FK)
    db.commit()
    if photo:
        toolkit.delete_file(photo)


# --- Car photo (US-02, US-19, #204) ------------------------------------------------------

MAX_PHOTO_BYTES = 5_000_000
# Checked against the file's own first bytes, not the Content-Type the client claims.
PHOTO_TYPES = {"jpg": "image/jpeg", "png": "image/png", "webp": "image/webp"}


def _photo_type(data: bytes) -> str | None:
    if data.startswith(b"\xff\xd8\xff"):
        return "jpg"
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "png"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "webp"
    return None


def set_photo(
    db: Session, owner_id: int, vehicle_id: int, data: bytes, now: datetime
) -> VehicleOut:
    v = get(db, owner_id, vehicle_id)
    if len(data) > MAX_PHOTO_BYTES:
        raise ApiError(413, "photo_too_large", "Photos can be up to 5 MB")
    ext = _photo_type(data)
    if ext is None:
        raise ApiError(415, "unsupported_photo", "Use a JPEG, PNG or WebP photo")
    key = f"vehicles/{v.id}/{uuid4().hex}.{ext}"
    try:
        toolkit.put_file(key, data, PHOTO_TYPES[ext])
    except toolkit.StorageUnavailable as e:
        raise ApiError(503, "storage_unavailable", "Photo upload isn't available right now") from e
    old, v.photo_key, v.photo_updated_at = v.photo_key, key, now
    db.commit()
    if old:
        toolkit.delete_file(old)
    return to_out(db, v)


def get_photo(db: Session, owner_id: int, vehicle_id: int) -> tuple[bytes, str]:
    v = get(db, owner_id, vehicle_id)
    if not v.photo_key:
        raise ApiError(404, "not_found", "This car has no photo")
    try:
        data = toolkit.get_file(v.photo_key)
    except toolkit.StorageUnavailable as e:
        raise ApiError(503, "storage_unavailable", "The photo isn't available right now") from e
    return data, PHOTO_TYPES[v.photo_key.rsplit(".", 1)[1]]


def delete_photo(db: Session, owner_id: int, vehicle_id: int) -> VehicleOut:
    v = get(db, owner_id, vehicle_id)
    old, v.photo_key, v.photo_updated_at = v.photo_key, None, None
    db.commit()
    if old:
        toolkit.delete_file(old)
    return to_out(db, v)
