"""The mechanic app's routes (#194): My listing (US-13, US-27, Figma M1-M3) and job requests
(FR-18, US-24 to US-26, Figma M4-M7). Drivers send requests from the app (#216, Figma F11)."""

from datetime import datetime, timedelta
from typing import Literal

from fastapi import APIRouter, BackgroundTasks, status
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.clock import Now
from app.core.config import get_settings
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.modules.auth.deps import CurrentUser, require_role
from app.modules.auth.models import User
from app.modules.devices import push
from app.modules.job_requests.models import JobRequest
from app.modules.job_requests.notify import notify_driver_decision, notify_mechanic_new_request
from app.modules.mechanics import matching, repository, service
from app.modules.mechanics.matching import haversine_km
from app.modules.mechanics.models import Mechanic, Neighbourhood, ServiceCategory
from app.modules.mechanics.schemas import MyListingOut
from app.modules.vehicles.models import Vehicle

router = APIRouter(prefix="/mechanic", tags=["mechanic app"], responses=ERRORS)
# Driver side (#216). Every route needs a driver: 401 without a token, 403 for other roles.
driver = APIRouter(tags=["job requests"], responses=ERRORS, dependencies=[require_role("driver")])


class DriverOut(BaseModel):
    name: str
    phone: str | None


class JobRequestOut(BaseModel):
    id: int
    source: Literal["driver", "nkenten"]
    title: str
    neighbourhood: str
    distance_km: float
    vehicle: str | None
    note: str | None
    status: Literal["pending", "accepted", "declined"]
    is_demo: bool
    created_at: datetime
    responded_at: datetime | None
    driver: DriverOut | None  # FR-18: only once accepted


class DeclineIn(BaseModel):
    reason: Literal["too_far", "busy", "not_my_job"] | None = None


def _listing(db: Session, user: User) -> Mechanic:
    m = db.scalar(select(Mechanic).where(Mechanic.user_id == user.id))
    if user.role != "mechanic" or m is None:
        raise ApiError(403, "forbidden", "Only a mechanic with a listing can use the mechanic app")
    return m


def _out(db: Session, m: Mechanic, r: JobRequest) -> JobRequestOut:
    n = db.get(Neighbourhood, r.neighbourhood)
    accepted = r.status == "accepted"
    return JobRequestOut(
        id=r.id,
        source=r.source,
        title=r.title,
        neighbourhood=r.neighbourhood,
        distance_km=round(haversine_km(m.lat, m.lng, n.lat, n.lng), 1),
        vehicle=r.vehicle,
        note=r.note,
        status=r.status,
        is_demo=r.is_demo,
        created_at=r.created_at,
        responded_at=r.responded_at,
        driver=DriverOut(name=r.driver_name, phone=None if r.is_demo else r.driver_phone)
        if accepted
        else None,
    )


def _pending(db: Session, m: Mechanic, request_id: int) -> JobRequest:
    r = db.get(JobRequest, request_id)
    if r is None or r.mechanic_id != m.id:
        raise ApiError(404, "not_found", "Request not found")
    if r.cancelled_at is not None:
        raise ApiError(409, "request_cancelled", "The driver cancelled this request")
    if r.status != "pending":
        raise ApiError(409, "request_closed", "This request has already been answered")
    return r


@router.get("/listing")
def my_listing(user: CurrentUser, db: DbSession, now: Now) -> MyListingOut:
    """M1-M3: the mechanic's own listing. `paused_reason` is sent only to this mechanic."""
    return service.my_listing(db, _listing(db, user), now=now)


@router.get("/requests")
def list_requests(user: CurrentUser, db: DbSession) -> list[JobRequestOut]:
    """M4/M7: pending and accepted requests, newest first. Declined ones are left out."""
    m = _listing(db, user)
    rows = db.scalars(
        select(JobRequest)
        .where(JobRequest.mechanic_id == m.id, JobRequest.status != "declined")
        .order_by(JobRequest.created_at.desc(), JobRequest.id.desc())
    )
    return [_out(db, m, r) for r in rows]


@router.post("/requests/{request_id}/accept")
def accept(
    request_id: int, user: CurrentUser, db: DbSession, now: Now, background: BackgroundTasks
) -> JobRequestOut:
    """M5: the driver's details come back only now. US-25: the driver gets a text and an
    email naming the mechanic, sent after the response (notify.py)."""
    m = _listing(db, user)
    r = _pending(db, m, request_id)
    if m.assessment_status == "suspended":
        raise ApiError(409, "listing_paused", "Your listing is paused")
    r.status, r.responded_at = "accepted", now
    db.commit()
    notify_driver_decision(background, _driver(db, r), m, r)
    if not r.is_demo:
        push.notify(
            background,
            db,
            r.driver_id,
            "driver",
            "Request accepted",
            f"{m.name} accepted your request ({r.title}) and will call you soon.",
            type="request_accepted",
            request_id=r.id,
        )
    return _out(db, m, r)


@router.post("/requests/{request_id}/decline")
def decline(
    request_id: int,
    user: CurrentUser,
    db: DbSession,
    now: Now,
    background: BackgroundTasks,
    body: DeclineIn | None = None,
) -> JobRequestOut:
    """M6: the optional reason is stored for Nkenten and never returned. A driver who asked
    from the app gets a text and an email (notify.py); the reason is never shared."""
    m = _listing(db, user)
    r = _pending(db, m, request_id)
    r.status, r.responded_at = "declined", now
    r.decline_reason = body.reason if body else None
    db.commit()
    notify_driver_decision(background, _driver(db, r), m, r)
    if not r.is_demo:
        push.notify(
            background,
            db,
            r.driver_id,
            "driver",
            "Request declined",
            f"{m.name} can't take your request ({r.title}). Try another garage.",
            type="request_declined",
            request_id=r.id,
        )
    return _out(db, m, r)


def _driver(db: Session, r: JobRequest) -> User | None:
    return db.get(User, r.driver_id) if r.driver_id else None


# ---- Driver side (#216) ----------------------------------------------------------------


class RequestIn(BaseModel):
    service: str = Field(examples=["brake_service"])
    neighbourhood: str | None = Field(None, description="Search area; default the listing's")
    vehicle_id: int | None = Field(None, description="One of the driver's own vehicles")
    note: str | None = Field(None, max_length=300)


class MyRequestOut(BaseModel):
    id: int
    mechanic_id: str
    mechanic_name: str
    title: str
    neighbourhood: str
    vehicle: str | None
    note: str | None
    status: Literal["pending", "accepted", "declined", "cancelled"]
    is_demo: bool
    created_at: datetime
    responded_at: datetime | None
    # Once accepted, the phone on the garage's linked account (FR-18 both ways). Null before
    # then, for demo garages (D-007), or when the account has no phone.
    mechanic_phone: str | None


def _mine(m: Mechanic, r: JobRequest, owner: User | None) -> MyRequestOut:
    share = r.status == "accepted" and not r.is_demo and owner is not None
    return MyRequestOut(
        id=r.id,
        mechanic_id=m.id,
        mechanic_name=m.name,
        title=r.title,
        neighbourhood=r.neighbourhood,
        vehicle=r.vehicle,
        note=r.note,
        status="cancelled" if r.cancelled_at else r.status,
        is_demo=r.is_demo,
        created_at=r.created_at,
        responded_at=r.responded_at,
        mechanic_phone=owner.phone if share else None,
    )


DAILY_REQUESTS = 3  # real requests per driver in 24 h, as USSD: the toolkit allows 50 SMS a day


@driver.post("/mechanics/{mechanic_id}/requests", status_code=status.HTTP_201_CREATED)
def request_mechanic(
    mechanic_id: str,
    body: RequestIn,
    user: CurrentUser,
    db: DbSession,
    now: Now,
    background: BackgroundTasks,
) -> MyRequestOut:
    """F11: send a pending request (`source: driver`). The driver's phone stays hidden from
    the mechanic until they accept (FR-18); demo listings never get one (D-007). The mechanic
    gets a text and an email, sent after the response, if their account has a phone or an
    email (notify.py)."""
    m = repository.get(db, mechanic_id)
    if m is None or (m.is_demo and not get_settings().demo_mode):
        raise ApiError(404, "not_found", "This mechanic isn't available")
    # Suspension also unpublishes, so check it first.
    if m.assessment_status == "suspended":
        raise ApiError(409, "listing_paused", "This garage isn't taking requests right now")
    if not m.published:
        raise ApiError(404, "not_found", "This mechanic isn't available")
    category = db.get(ServiceCategory, body.service)
    if category is None or body.service not in {s.category_id for s in m.services}:
        raise ApiError(400, "service_not_offered", "This garage doesn't offer that service")
    area = m.neighbourhood
    if body.neighbourhood:
        try:
            area = matching.resolve_neighbourhood(
                body.neighbourhood, repository.list_neighbourhoods(db)
            ).name
        except matching.MatchingError as e:
            raise service._api_error(e) from e
    vehicle = None
    if body.vehicle_id is not None:
        v = db.get(Vehicle, body.vehicle_id)
        if v is None or v.owner_id != user.id:
            raise ApiError(404, "not_found", "Vehicle not found")
        vehicle = f"{v.make} {v.model} {v.model_year}"[:80]
    pending = select(JobRequest.id).where(
        JobRequest.driver_id == user.id,
        JobRequest.mechanic_id == m.id,
        JobRequest.status == "pending",
    )
    if db.scalar(pending) is not None:
        raise ApiError(
            409, "request_pending", "You already sent this garage a request. Wait for its answer."
        )
    # Each real request texts a mechanic, so cap them (demo requests text no one, D-007).
    if not m.is_demo:
        sent = db.scalar(
            select(func.count(JobRequest.id)).where(
                JobRequest.driver_id == user.id,
                JobRequest.is_demo.is_(False),
                JobRequest.created_at > now - timedelta(hours=24),
            )
        )
        if sent >= DAILY_REQUESTS:
            raise ApiError(
                429,
                "daily_limit",
                f"You've sent {DAILY_REQUESTS} requests today. Please try again tomorrow.",
            )
    r = JobRequest(
        mechanic_id=m.id,
        source="driver",
        title=category.label,
        neighbourhood=area,
        vehicle=vehicle,
        note=body.note,
        driver_id=user.id,
        driver_name=user.full_name,
        driver_phone=None if m.is_demo else user.phone,
        is_demo=m.is_demo,
        status="pending",
        created_at=now,
    )
    db.add(r)
    db.commit()
    owner = db.get(User, m.user_id) if m.user_id else None
    notify_mechanic_new_request(background, owner, r)
    if not r.is_demo:
        push.notify(
            background,
            db,
            m.user_id,
            "mechanic",
            "New request",
            f"{r.title} near {r.neighbourhood}. Open to accept or decline.",
            type="new_request",
            request_id=r.id,
        )
    return _mine(m, r, owner)


@driver.get("/me/requests")
def my_requests(user: CurrentUser, db: DbSession) -> list[MyRequestOut]:
    """My requests: the driver's own requests with their status, newest first."""
    rows = db.execute(
        select(JobRequest, Mechanic, User)
        .join(Mechanic, Mechanic.id == JobRequest.mechanic_id)
        .outerjoin(User, User.id == Mechanic.user_id)
        .where(JobRequest.driver_id == user.id)
        .order_by(JobRequest.created_at.desc(), JobRequest.id.desc())
    )
    return [_mine(m, r, owner) for r, m, owner in rows]


@driver.post("/me/requests/{request_id}/cancel")
def cancel_my_request(request_id: int, user: CurrentUser, db: DbSession, now: Now) -> MyRequestOut:
    """The driver withdraws a request while it is still pending. 404 for someone else's,
    409 `request_closed` once answered or already cancelled. The mechanic's list drops it."""
    r = db.get(JobRequest, request_id)
    if r is None or r.driver_id != user.id:
        raise ApiError(404, "not_found", "Request not found")
    if r.status != "pending":
        raise ApiError(409, "request_closed", "This request is no longer waiting for a reply")
    r.status, r.cancelled_at = "declined", now
    db.commit()
    m = db.get(Mechanic, r.mechanic_id)
    return _mine(m, r, None)
