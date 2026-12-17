"""Mechanic search, profiles and availability (#107) and the admin listings API (#108).
Complaint routes are admin-only stubs until #126."""

from datetime import UTC, datetime
from typing import Annotated

from fastapi import APIRouter, Query, status

from app.core.clock import Now
from app.core.config import get_settings
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.core.pagination import Page, Paging
from app.modules.auth.deps import CurrentUser
from app.modules.mechanics import service
from app.modules.mechanics.schemas import (
    AdminMechanicOut,
    AssessmentIn,
    AssessmentStatus,
    AvailabilityIn,
    AvailabilityOut,
    ComplaintIn,
    ComplaintOut,
    ComplaintPatch,
    MechanicProfile,
    NeighbourhoodOut,
    SearchResponse,
    ServiceCategoryOut,
)
from app.modules.staff.rbac import READ, WRITE, require_staff, staff_role_of

router = APIRouter(tags=["mechanics"], responses=ERRORS)
# Every admin route, stubs included, needs a staff role: 401 without a token, 403 otherwise
# (#108). Reading is open to every staff role; changes need an Owner or Reviewer (#226).
admin = APIRouter(
    prefix="/admin", tags=["admin"], responses=ERRORS, dependencies=[require_staff(*READ)]
)
CAN_CHANGE = [require_staff(*WRITE)]

_AT = datetime(2026, 11, 23, 6, tzinfo=UTC)
# Example data for the complaint stubs below (#126).
_COMPLAINT = ComplaintOut(
    id=1,
    mechanic_id="M08",
    description="Demo complaint",
    mechanic_response=None,
    status="open",
    created_at=_AT,
    resolved_at=None,
)


@router.get("/service-categories")
def list_service_categories(db: DbSession) -> list[ServiceCategoryOut]:
    """US-08 service picker. `searchable: false` (e.g. ev_high_voltage) can't be searched yet."""
    return service.list_categories(db)


@router.get("/neighbourhoods")
def list_neighbourhoods(db: DbSession) -> list[NeighbourhoodOut]:
    """US-08, US-09 type-ahead picker (#33). Names only; centroids stay server-side."""
    return service.list_neighbourhoods(db)


@router.get("/mechanics/search")
def search_mechanics(
    db: DbSession,
    now: Now,
    service_id: Annotated[str, Query(alias="service", examples=["brake_service"])],
    neighbourhood: str | None = None,
    lat: Annotated[float | None, Query(ge=-90, le=90)] = None,
    lng: Annotated[float | None, Query(ge=-180, le=180)] = None,
    radius_km: Annotated[int, Query(description="10, 20 or 40")] = 10,
    include_unavailable: bool = False,
) -> SearchResponse:
    """US-08, US-09, US-10. Exactly one origin: `neighbourhood` or both `lat`+`lng`
    (else 422 `invalid_origin`). 422 `invalid_radius` unless 10/20/40. 400
    `unsupported_service` (incl. ev_high_voltage) or `unknown_neighbourhood` (+
    `details.suggestions`). Empty results carry `message` and `suggest_radius_km` (#33).
    Coordinates are used for this request only: never stored, and redacted from access logs.
    """
    return service.search(
        db,
        service=service_id,
        neighbourhood=neighbourhood,
        lat=lat,
        lng=lng,
        radius_km=radius_km,
        include_unavailable=include_unavailable,
        now=now,
        demo_mode=get_settings().demo_mode,
    )


@router.get("/mechanics/{mechanic_id}")
def get_mechanic(mechanic_id: str, db: DbSession, now: Now) -> MechanicProfile:
    """US-11. 404 for missing, suspended or unpublished listings, and for demo records
    outside demo mode, even from a saved link."""
    return service.profile(db, mechanic_id, now=now, demo_mode=get_settings().demo_mode)


@router.put("/mechanics/{mechanic_id}/availability")
def report_availability(
    mechanic_id: str, body: AvailabilityIn, user: CurrentUser, db: DbSession, now: Now
) -> AvailabilityOut:
    """US-13. The mechanic linked to this listing, or an admin (else 403; 401 if not signed
    in). The server sets `reported_at`; the change is logged with who made it (MT-14).
    Staff need an Owner or Reviewer role; a Viewer gets 403 (#226)."""
    if user.role == "admin" and staff_role_of(db, user) not in WRITE:
        raise ApiError(403, "forbidden", "Your role can view listings but not change them")
    return service.report_availability(db, mechanic_id, body, user, now=now)


# ---- Admin (#108) ----------------------------------------------------------------------


@admin.get("/mechanics")
def admin_list_mechanics(
    db: DbSession,
    now: Now,
    page: Paging,
    status_filter: Annotated[AssessmentStatus | None, Query(alias="status")] = None,
    q: Annotated[str | None, Query(max_length=80, description="Garage name, ID or area")] = None,
) -> Page[AdminMechanicOut]:
    """All listings, including suspended, unpublished and demo records, by ID. Each item has
    its change history, newest first. `?status=` filters by assessment status, and `?q=`
    searches the garage name, ID and area (case doesn't matter)."""
    return service.admin_list(db, status_filter, page, now=now, q=q)


@admin.get("/mechanics/{mechanic_id}")
def admin_get_mechanic(mechanic_id: str, db: DbSession, now: Now) -> AdminMechanicOut:
    """MT-14: admins can open suspended and unpublished listings and see the change history."""
    return service.admin_get(db, mechanic_id, now=now)


@admin.put("/mechanics/{mechanic_id}/assessment", dependencies=CAN_CHANGE)
def admin_update_assessment(
    mechanic_id: str, body: AssessmentIn, user: CurrentUser, db: DbSession, now: Now
) -> AdminMechanicOut:
    """US-12, US-14. 422 if `assessed` (overall or per service) lacks assessor and date, or
    `suspended` lacks a reason. 400 `future_date` or `unknown_category`. Suspending unpublishes
    the listing, so it leaves search and profile at once; leaving `suspended` republishes it.
    Every changed field is written to the change history."""
    return service.update_assessment(db, mechanic_id, body, user, now=now)


# ---- Complaints: stubs until #126 (admin only) -----------------------------------------


@admin.get("/mechanics/{mechanic_id}/complaints")
def admin_list_complaints(mechanic_id: str) -> list[ComplaintOut]:
    return [_COMPLAINT]


@admin.post(
    "/mechanics/{mechanic_id}/complaints",
    status_code=status.HTTP_201_CREATED,
    dependencies=CAN_CHANGE,
)
def admin_create_complaint(mechanic_id: str, body: ComplaintIn) -> ComplaintOut:
    """US-14."""
    return _COMPLAINT


@admin.patch("/complaints/{complaint_id}", dependencies=CAN_CHANGE)
def admin_update_complaint(complaint_id: int, body: ComplaintPatch) -> ComplaintOut:
    """Attach the mechanic's response and/or resolve. Upholding does not auto-suspend."""
    return _COMPLAINT
