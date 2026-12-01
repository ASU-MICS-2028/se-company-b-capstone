"""Mechanic search, profile and availability use cases (#107; US-08 to US-11, US-13).

Maps database rows to the pure matching engine's inputs (``matching.py``, ADR-002) and its
results to the API schemas. Search coordinates are used for the request only: never stored,
never logged (MT-15).
"""

from datetime import datetime

from sqlalchemy.orm import Session

from app.core.errors import ApiError
from app.modules.auth.models import User
from app.modules.mechanics import matching, repository
from app.modules.mechanics.models import Mechanic
from app.modules.mechanics.schemas import (
    AvailabilityIn,
    AvailabilityOut,
    ContactOut,
    MechanicProfile,
    MechanicServiceOut,
    NeighbourhoodOut,
    SearchResponse,
    SearchResult,
    ServiceCategoryOut,
)

# MatchingError code -> HTTP status (contract: 422 malformed request, 400 domain rejection)
_ERROR_STATUS = {
    "invalid_radius": 422,
    "invalid_coordinates": 422,
    "unsupported_service": 400,
    "unknown_neighbourhood": 400,
}


# --- Reference lists ------------------------------------------------------------------


def list_categories(db: Session) -> list[ServiceCategoryOut]:
    return [
        ServiceCategoryOut(id=c.id, label=c.label, searchable=c.searchable)
        for c in repository.list_categories(db)
    ]


def list_neighbourhoods(db: Session) -> list[NeighbourhoodOut]:
    """Names only; centroids stay server-side."""
    return [NeighbourhoodOut(name=n.name) for n in repository.list_neighbourhoods(db)]


# --- Row -> engine mapping --------------------------------------------------------------


def _listing(m: Mechanic) -> matching.Listing:
    return matching.Listing(
        id=m.id,
        name=m.name,
        neighbourhood=m.neighbourhood,
        lat=m.lat,
        lng=m.lng,
        service_radius_km=m.service_radius_km,
        assessment_status=m.assessment_status,
        assessed_on=m.assessed_on.isoformat() if m.assessed_on else None,
        services={s.category_id: s.verification for s in m.services},
        availability_status=m.availability_status,
        availability_updated_at=m.availability_updated_at,
        is_demo=m.is_demo,
        published=m.published,
    )


def _categories(db: Session) -> dict[str, matching.ServiceCategory]:
    return {
        c.id: matching.ServiceCategory(c.id, c.label, c.searchable)
        for c in repository.list_categories(db)
    }


def _availability(status: str, reported_at: datetime | None, raw: str | None) -> AvailabilityOut:
    """Effective status from the engine (24 h freshness) plus what was last reported."""
    return AvailabilityOut(
        status=status, reported_status=raw if reported_at else None, reported_at=reported_at
    )


def _api_error(e: matching.MatchingError) -> ApiError:
    details = {"suggestions": list(e.suggestions)} if e.suggestions else None
    return ApiError(_ERROR_STATUS.get(e.code, 400), e.code, str(e), details)


# --- Search (US-08, US-09, US-10) -------------------------------------------------------


def search(
    db: Session,
    *,
    service: str,
    neighbourhood: str | None,
    lat: float | None,
    lng: float | None,
    radius_km: int,
    include_unavailable: bool,
    now: datetime,
    demo_mode: bool,
) -> SearchResponse:
    has_coords = lat is not None or lng is not None
    if (neighbourhood is None) == (not has_coords) or (has_coords and (lat is None or lng is None)):
        raise ApiError(
            422, "invalid_origin", "Give exactly one origin: a neighbourhood, or both lat and lng"
        )
    if radius_km not in matching.RADIUS_STEPS_KM:  # malformed (422) before domain checks (400)
        raise ApiError(
            422, "invalid_radius", f"Radius must be one of {matching.RADIUS_STEPS_KM} km"
        )
    rows = repository.list_listings(db)
    try:
        if neighbourhood is not None:
            areas = [
                matching.Neighbourhood(n.name, n.lat, n.lng)
                for n in repository.list_neighbourhoods(db)
            ]
            origin = matching.neighbourhood_origin(neighbourhood, areas)
        else:
            origin = matching.coordinates_origin(lat, lng)
        result = matching.search(
            [_listing(m) for m in rows],
            _categories(db),
            service=service,
            origin=origin,
            radius_km=radius_km,
            include_unavailable=include_unavailable,
            now=now,
            demo_mode=demo_mode,
        )
    except matching.MatchingError as e:
        raise _api_error(e) from None

    raw_status = {m.id: m.availability_status for m in rows}

    def out(m: matching.Match) -> SearchResult:
        return SearchResult(
            id=m.mechanic_id,
            name=m.name,
            neighbourhood=m.neighbourhood,
            distance_km=float(m.distance_km),
            availability=_availability(m.availability, m.reported_at, raw_status[m.mechanic_id]),
            assessment_status=m.assessment_status,
            service_verification=m.service_verification,
            assessed_on=m.assessed_on,
            is_demo=m.is_demo,
        )

    return SearchResponse(
        service=result.service,
        radius_km=result.radius_km,
        origin_precision=result.origin_precision,
        assessed=[out(m) for m in result.assessed],
        not_assessed=[out(m) for m in result.not_assessed],
        suggest_radius_km=result.suggest_radius_km,
        hidden_unavailable=result.hidden_unavailable,
        message=result.message,
    )


# --- Profile (US-11) --------------------------------------------------------------------


def _visible(m: Mechanic | None, demo_mode: bool) -> bool:
    """Same gate as search: drivers never see suspended, unpublished or out-of-mode demos."""
    return (
        m is not None
        and m.published
        and m.assessment_status != "suspended"
        and (demo_mode or not m.is_demo)
    )


def profile(db: Session, mechanic_id: str, *, now: datetime, demo_mode: bool) -> MechanicProfile:
    m = repository.get(db, mechanic_id)
    if not _visible(m, demo_mode):
        # One 404 for missing, suspended, unpublished and demo-off: IDs known earlier
        # (saved links) reveal nothing (matching spec, US-11).
        raise ApiError(404, "not_found", "This mechanic isn't available")
    labels = {c.id: c.label for c in repository.list_categories(db)}
    services = [
        MechanicServiceOut(
            category=s.category_id,
            label=labels.get(s.category_id, s.category_id),
            verification=s.verification,
            assessed_on=s.assessed_on,
        )
        for s in sorted(m.services, key=lambda s: labels.get(s.category_id, s.category_id))
    ]
    status, reported_at = matching.effective_availability(_listing(m), now)
    return MechanicProfile(
        id=m.id,
        name=m.name,
        neighbourhood=m.neighbourhood,
        service_radius_km=m.service_radius_km,
        assessment_status=m.assessment_status,
        assessed_on=m.assessed_on,
        assessor=m.assessor,
        assessment_basis=m.assessment_basis,
        assessed_services=[s for s in services if s.verification == "assessed"],
        other_services=[s for s in services if s.verification != "assessed"],
        availability=_availability(status, reported_at, m.availability_status),
        # Live phone numbers have no column yet (contact_mode TODO(A&E)); demos never get one.
        contact=ContactOut(
            mode="demo_dialog" if m.is_demo else m.contact_mode, display_name=m.name, phone=None
        ),
        is_demo=m.is_demo,
    )


# --- Availability (US-13) ---------------------------------------------------------------


def report_availability(
    db: Session, mechanic_id: str, body: AvailabilityIn, user: User, *, now: datetime
) -> AvailabilityOut:
    """The mechanic linked to the listing, or an admin. The server sets the time; every change
    is logged with who made it (MT-14)."""
    m = repository.get(db, mechanic_id)
    if m is None:
        raise ApiError(404, "not_found", "Mechanic not found")
    own_listing = user.role == "mechanic" and m.user_id == user.id
    if not (user.role == "admin" or own_listing):
        raise ApiError(403, "forbidden", "Only this mechanic or an admin can update availability")
    repository.set_availability(db, m, body.status, now, user.id)
    db.commit()
    return _availability(body.status, now, body.status)
