"""The mechanic app's routes (#194): My listing (US-13, US-27, Figma M1-M3) and job requests
(FR-18, US-24 to US-26, Figma M4-M7)."""

from datetime import datetime
from typing import Literal

from fastapi import APIRouter, BackgroundTasks
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core import toolkit
from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.modules.auth.deps import CurrentUser
from app.modules.auth.models import User
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics import service
from app.modules.mechanics.matching import haversine_km
from app.modules.mechanics.models import Mechanic, Neighbourhood
from app.modules.mechanics.schemas import MyListingOut

router = APIRouter(prefix="/mechanic", tags=["mechanic app"], responses=ERRORS)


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
    """M5: the driver's details come back only now. US-25: the driver gets a text naming the
    mechanic, sent after the response. Demo requests never text anyone (D-007)."""
    m = _listing(db, user)
    r = _pending(db, m, request_id)
    if m.assessment_status == "suspended":
        raise ApiError(409, "listing_paused", "Your listing is paused")
    r.status, r.responded_at = "accepted", now
    db.commit()
    if not r.is_demo and r.driver_phone:
        background.add_task(
            toolkit.send_sms,
            r.driver_phone,
            f"AutoCare: {m.name[:60]} accepted your request ({r.title[:40]}) "
            "and will call you soon.",
        )
    return _out(db, m, r)


@router.post("/requests/{request_id}/decline")
def decline(
    request_id: int, user: CurrentUser, db: DbSession, now: Now, body: DeclineIn | None = None
) -> JobRequestOut:
    """M6: the optional reason is stored for Nkenten and never returned."""
    m = _listing(db, user)
    r = _pending(db, m, request_id)
    r.status, r.responded_at = "declined", now
    r.decline_reason = body.reason if body else None
    db.commit()
    return _out(db, m, r)
