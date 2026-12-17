"""Users and Usage pages for the admin console (#226).

Privacy (Ghana Data Protection Act, NFR-06, NFR-07):
- Users (Owners only) shows as little as possible: contact details are masked, there are no
  vehicle details, service history or locations, and search needs an exact email or phone.
- Usage is worked out from data we already store when the page loads. Nothing new is
  recorded. Counts about drivers from 1 to 4 come back as null ("fewer than 5") so no one
  can be singled out. Counts about mechanics are about businesses and are shown in full.
"""

import re
from datetime import date, datetime, timedelta
from typing import Annotated, Literal

from fastapi import APIRouter, Query
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.core.pagination import Page, Paging
from app.modules.auth.models import User
from app.modules.auth.schemas import normalise_phone
from app.modules.job_requests.models import STATUSES as JOB_STATUSES
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics import matching
from app.modules.mechanics.models import (
    ASSESSMENT_STATUSES,
    COMPLAINT_STATUSES,
    Complaint,
    Mechanic,
)
from app.modules.mechanics.service import _listing
from app.modules.service_logs.models import ServiceLog
from app.modules.staff.rbac import OWNER, READ, require_staff, staff_role_of
from app.modules.vehicles.models import Vehicle, VehicleModel

router = APIRouter(prefix="/admin", tags=["admin: insights"], responses=ERRORS)

MIN_COUNT = 5  # driver counts below this (but above 0) are withheld
WEEKS = 8  # default trend length
MAX_WEEKS = 52


# ---- Users (Owner only) ----------------------------------------------------------------


class UserRow(BaseModel):
    id: int
    full_name: str
    role: Literal["driver", "mechanic", "admin"]
    staff_role: str | None
    email: str | None = Field(description="Masked, e.g. a***@gmail.com")
    phone: str | None = Field(description="Masked, e.g. +233 24 *** 4567")
    joined_at: datetime
    last_sign_in_at: datetime | None
    vehicles: int
    services_logged: int


def mask_email(email: str | None) -> str | None:
    if not email or "@" not in email:
        return None
    name, domain = email.split("@", 1)
    return f"{name[0]}***@{domain}"


def mask_phone(phone: str | None) -> str | None:
    if not phone:
        return None
    m = re.fullmatch(r"\+233(\d{2})\d{3}(\d{4})", phone)
    return f"+233 {m[1]} *** {m[2]}" if m else f"{phone[:4]} *** {phone[-4:]}"


def _counts(db: Session, user_ids: list[int]) -> tuple[dict[int, int], dict[int, int]]:
    cars = dict(
        db.execute(
            select(Vehicle.owner_id, func.count())
            .where(Vehicle.owner_id.in_(user_ids))
            .group_by(Vehicle.owner_id)
        ).all()
    )
    logs = dict(
        db.execute(
            select(Vehicle.owner_id, func.count(ServiceLog.id))
            .join(ServiceLog, ServiceLog.vehicle_id == Vehicle.id)
            .where(Vehicle.owner_id.in_(user_ids))
            .group_by(Vehicle.owner_id)
        ).all()
    )
    return cars, logs


@router.get("/users", dependencies=[require_staff(*OWNER)])
def list_users(
    db: DbSession,
    page: Paging,
    role: Literal["driver", "mechanic", "admin"] | None = None,
    q: Annotated[
        str | None, Query(max_length=254, description="An exact email or phone number")
    ] = None,
) -> Page[UserRow]:
    """Owner only. Newest first. `q` matches an exact email or phone (local `024…` works);
    there is no partial search, so the list can't be used to trawl for people."""
    query = select(User)
    if role:
        query = query.where(User.role == role)
    if q and q.strip():
        q = q.strip()
        query = query.where(
            User.email == q.lower() if "@" in q else User.phone == normalise_phone(q)
        )
    total = db.scalar(select(func.count()).select_from(query.subquery()))
    rows = db.scalars(
        query.order_by(User.created_at.desc(), User.id.desc())
        .offset((page.page - 1) * page.page_size)
        .limit(page.page_size)
    ).all()
    cars, logs = _counts(db, [u.id for u in rows])
    items = [
        UserRow(
            id=u.id,
            full_name=u.full_name,
            role=u.role,
            staff_role=staff_role_of(db, u),
            email=mask_email(u.email),
            phone=mask_phone(u.phone),
            joined_at=u.created_at,
            last_sign_in_at=u.last_sign_in_at,
            vehicles=cars.get(u.id, 0),
            services_logged=logs.get(u.id, 0),
        )
        for u in rows
    ]
    return Page(items=items, page=page.page, page_size=page.page_size, total=total)


# ---- Usage (every staff role) ----------------------------------------------------------


class Count(BaseModel):
    label: str
    count: int | None = Field(description="null means fewer than 5")


class Week(BaseModel):
    week_start: date = Field(description="Monday")
    sign_ups: int | None
    services_logged: int | None


class UsageOut(BaseModel):
    generated_at: datetime
    min_count: int = Field(MIN_COUNT, description="Driver counts from 1 to min_count-1 are null")
    drivers: int | None
    new_drivers_7d: int | None
    vehicles: int | None
    vehicles_by_model: list[Count]
    services_logged: int | None
    services_logged_7d: int | None
    weekly: list[Week]
    period_start: date = Field(description="Monday the trend starts on")
    period_sign_ups: int | None = Field(description="New drivers in the period")
    period_services_logged: int | None = Field(description="Services logged in the period")
    listings: int
    listings_by_status: list[Count]
    published: int
    available_now: int
    job_requests_by_status: list[Count]
    complaints_by_status: list[Count]


def k(n: int) -> int | None:
    """Withhold small driver counts (k-anonymity style): 0 stays 0, 1-4 become null."""
    return n if n == 0 or n >= MIN_COUNT else None


def _monday(d: date) -> date:
    return d - timedelta(days=d.weekday())


def _by(db: Session, column, values: tuple[str, ...]) -> list[Count]:
    found = dict(db.execute(select(column, func.count()).group_by(column)).all())
    return [Count(label=v, count=found.get(v, 0)) for v in values]


@router.get("/usage", dependencies=[require_staff(*READ)])
def usage(
    db: DbSession,
    now: Now,
    weeks: Annotated[int, Query(ge=1, le=MAX_WEEKS, description="Weeks in the trend")] = WEEKS,
    since: Annotated[date | None, Query(description="Start the trend on this date's week")] = None,
) -> UsageOut:
    """Every staff role. Totals and weekly trends from stored data only; no tracking.
    `?weeks=` sets the trend length (1-52, default 8); `?since=` starts it on that date's week
    instead (400 `future_date` after today; at most 52 weeks)."""
    if since is not None:
        if since > now.date():
            raise ApiError(400, "future_date", "The start date can't be in the future")
        weeks = min(MAX_WEEKS, (_monday(now.date()) - _monday(since)).days // 7 + 1)
    week_ago = now - timedelta(days=7)
    drivers = select(User).where(User.role == "driver").subquery()
    driver_rows = db.execute(select(drivers.c.created_at)).scalars().all()
    log_rows = db.execute(select(ServiceLog.created_at)).scalars().all()

    first = _monday(now.date()) - timedelta(weeks=weeks - 1)
    weeks = [first + timedelta(weeks=i) for i in range(weeks)]

    def per_week(times: list[datetime]) -> list[int]:
        counts = dict.fromkeys(weeks, 0)
        for t in times:
            w = _monday(t.date())
            if w in counts:
                counts[w] += 1
        return [counts[w] for w in weeks]

    sign_ups, logged = per_week(driver_rows), per_week(log_rows)

    models = db.execute(
        select(VehicleModel.make, VehicleModel.model, func.count(Vehicle.id))
        .join(Vehicle, Vehicle.catalogue_id == VehicleModel.catalogue_id)
        .group_by(VehicleModel.make, VehicleModel.model)
        .order_by(func.count(Vehicle.id).desc())
    ).all()
    manual = db.scalar(select(func.count()).where(Vehicle.catalogue_id.is_(None)))
    by_model = [Count(label=f"{make} {model}", count=k(n)) for make, model, n in models]
    if manual:
        by_model.append(Count(label="Other (entered by hand)", count=k(manual)))

    mechanics = db.scalars(select(Mechanic)).all()
    available = sum(
        1
        for m in mechanics
        if m.published
        and m.assessment_status != "suspended"
        and matching.effective_availability(_listing(m), now)[0] == "available"
    )

    return UsageOut(
        generated_at=now,
        drivers=k(len(driver_rows)),
        new_drivers_7d=k(sum(1 for t in driver_rows if t >= week_ago)),
        vehicles=k(db.scalar(select(func.count(Vehicle.id)))),
        vehicles_by_model=by_model,
        services_logged=k(len(log_rows)),
        services_logged_7d=k(sum(1 for t in log_rows if t >= week_ago)),
        weekly=[
            Week(week_start=w, sign_ups=k(s), services_logged=k(n))
            for w, s, n in zip(weeks, sign_ups, logged, strict=True)
        ],
        period_start=first,
        period_sign_ups=k(sum(sign_ups)),
        period_services_logged=k(sum(logged)),
        listings=len(mechanics),
        listings_by_status=_by(db, Mechanic.assessment_status, ASSESSMENT_STATUSES),
        published=sum(1 for m in mechanics if m.published),
        available_now=available,
        job_requests_by_status=_by(db, JobRequest.status, JOB_STATUSES),
        complaints_by_status=_by(db, Complaint.status, COMPLAINT_STATUSES),
    )
