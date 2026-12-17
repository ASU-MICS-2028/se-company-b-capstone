"""Mechanic search, profile and availability use cases (#107; US-08 to US-11, US-13).

Maps database rows to the pure matching engine's inputs (``matching.py``, ADR-002) and its
results to the API schemas. Search coordinates are used for the request only: never stored,
never logged (MT-15).
"""

from datetime import datetime

from sqlalchemy.orm import Session

from app.core.errors import ApiError
from app.core.pagination import Page, PageParams
from app.modules.auth.models import User
from app.modules.mechanics import matching, repository
from app.modules.mechanics.models import Mechanic
from app.modules.mechanics.schemas import (
    AdminMechanicOut,
    AssessmentIn,
    AvailabilityIn,
    AvailabilityOut,
    ContactOut,
    MechanicChangeOut,
    MechanicProfile,
    MechanicServiceOut,
    MyListingOut,
    MyServiceOut,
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
        hidden_assessed=result.hidden_assessed,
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
    return _profile_out(m, _labels(db), now)


def _labels(db: Session) -> dict[str, str]:
    return {c.id: c.label for c in repository.list_categories(db)}


def _profile_out(m: Mechanic, labels: dict[str, str], now: datetime) -> MechanicProfile:
    """The shared profile shape (US-11), also the base of the admin view."""
    services = [
        MechanicServiceOut(
            category=s.category_id,
            label=labels.get(s.category_id, s.category_id),
            verification=s.verification,
            assessed_on=s.assessed_on,
            assessor=s.assessor if s.verification == "assessed" else None,
            basis=s.basis,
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
    if own_listing and m.assessment_status == "suspended":  # US-27, M3; admins still can
        raise ApiError(409, "listing_paused", "Your listing is paused")
    repository.set_availability(db, m, body.status, now, user.id)
    db.commit()
    return _availability(body.status, now, body.status)


def my_listing(db: Session, m: Mechanic, *, now: datetime) -> MyListingOut:
    """M1-M3 (#194): the mechanic's own view, including why it is paused (US-27)."""
    labels = _labels(db)
    status, reported_at = matching.effective_availability(_listing(m), now)
    paused = m.assessment_status == "suspended"
    return MyListingOut(
        id=m.id,
        name=m.name,
        neighbourhood=m.neighbourhood,
        service_radius_km=m.service_radius_km,
        services=[
            MyServiceOut(
                category=s.category_id,
                label=labels.get(s.category_id, s.category_id),
                verification=s.verification,
            )
            for s in sorted(m.services, key=lambda s: labels.get(s.category_id, s.category_id))
        ],
        availability=_availability(status, reported_at, m.availability_status),
        published=m.published,
        paused=paused,
        paused_reason=m.suspension_reason if paused else None,
        is_demo=m.is_demo,
    )


# --- Admin (#108; US-12, US-14) ---------------------------------------------------------


def _admin_out(
    m: Mechanic, labels: dict[str, str], history: list, now: datetime
) -> AdminMechanicOut:
    return AdminMechanicOut(
        **_profile_out(m, labels, now).model_dump(),
        published=m.published,
        suspension_reason=m.suspension_reason,
        owner_name=m.owner_name,
        owner_phone=m.owner_phone,
        references=m.owner_references,
        history=[MechanicChangeOut.model_validate(c, from_attributes=True) for c in history],
    )


def admin_list(
    db: Session, status: str | None, page: PageParams, *, now: datetime, q: str | None = None
) -> Page[AdminMechanicOut]:
    """Every listing, including suspended, unpublished and demo records in any mode."""
    rows, total = repository.list_admin(
        db, status, (page.page - 1) * page.page_size, page.page_size, q
    )
    labels, logs = _labels(db), repository.history(db, [m.id for m in rows])
    items = [_admin_out(m, labels, logs[m.id], now) for m in rows]
    return Page(items=items, page=page.page, page_size=page.page_size, total=total)


def _get_any(db: Session, mechanic_id: str) -> Mechanic:
    m = repository.get(db, mechanic_id)
    if m is None:
        raise ApiError(404, "not_found", "Mechanic not found")
    return m


def admin_get(db: Session, mechanic_id: str, *, now: datetime) -> AdminMechanicOut:
    """MT-14: admins can open suspended and unpublished listings, with the change history."""
    m = _get_any(db, mechanic_id)
    return _admin_out(m, _labels(db), repository.history(db, [m.id])[m.id], now)


def update_assessment(
    db: Session, mechanic_id: str, body: AssessmentIn, admin: User, *, now: datetime
) -> AdminMechanicOut:
    """US-12, US-14. Every changed field is logged with old and new value and who changed it.
    Overall fields left out of the request keep their current value; null clears them.

    Suspending unpublishes the listing, so it leaves search and profile at once (the matching
    engine and the profile gate skip it). Moving out of `suspended` republishes it and clears
    the reason. Services not listed in the request are left unchanged.
    """
    m = _get_any(db, mechanic_id)
    today = now.date()
    dates = [body.assessed_on, *(s.assessed_on for s in body.services or [])]
    if any(d and d > today for d in dates):
        raise ApiError(400, "future_date", "Assessment dates cannot be in the future")
    known = repository.category_ids(db)
    unknown = sorted({s.category for s in body.services or []} - known)
    if unknown:
        raise ApiError(
            400, "unknown_category", f"Unknown service category: {', '.join(unknown)}", unknown
        )

    suspended = body.assessment_status == "suspended"
    # Omitted fields keep their value, so suspending doesn't erase who assessed the garage and
    # when (US-12); an explicit null clears a field. Review of #157.
    sent = body.model_fields_set

    def keep(field: str):
        return getattr(body, field) if field in sent else getattr(m, field)

    # Lifting a suspension republishes a seed listing, but an admin-added one (it has an owner
    # phone) only once a service is assessed (H6, review of #209).
    lifted = m.assessment_status == "suspended" and (
        not m.owner_phone or any(s.verification == "assessed" for s in m.services)
    )
    changes = {
        "assessment_status": body.assessment_status,
        "assessed_on": keep("assessed_on"),
        "assessor": keep("assessor"),
        "assessment_basis": keep("assessment_basis"),
        "suspension_reason": body.suspension_reason if suspended else None,
        "published": False if suspended else (True if lifted else m.published),
    }

    def apply(target, prefix: str, values: dict, new_row: bool = False) -> None:
        for field, new in values.items():
            old = None if new_row else getattr(target, field)
            if old != new:
                repository.log_change(db, m.id, prefix + field, old, new, admin.id, now)
            setattr(target, field, new)

    apply(m, "", changes)
    for s in body.services or []:
        row, new_row = repository.upsert_service(db, m, s.category)
        assessed = s.verification == "assessed"
        # Same rule as the overall fields: an omitted basis keeps its value, null clears it.
        basis = s.basis if "basis" in s.model_fields_set else row.basis
        apply(
            row,
            f"services.{s.category}.",
            {
                "verification": s.verification,
                "assessor": s.assessor if assessed else None,
                "assessed_on": s.assessed_on if assessed else None,
                "basis": basis if assessed else None,
            },
            new_row,
        )
    # H6 (#162): a listing an admin added reaches drivers when a service is first assessed.
    # Seed listings have no owner phone, so their `published` flag is left alone.
    if (
        m.owner_phone
        and not m.published
        and m.assessment_status != "suspended"
        and any(s.verification == "assessed" for s in m.services)
    ):
        repository.log_change(db, m.id, "published", False, True, admin.id, now)
        m.published = True
    db.commit()
    return admin_get(db, m.id, now=now)
