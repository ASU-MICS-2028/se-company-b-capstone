"""Add a mechanic and invite the owner by SMS (#162, US-23, US-28, FR-19; Figma H6, H6s, M0).

The admin adds a listing; the owner gets a one-time code by SMS through the shared toolkit
(#204) and types it into the app to set a password. The code never appears in a URL path,
so it never reaches the access logs (review of #197). The listing stays out of driver search
until an admin first assesses a service (mechanics.service.update_assessment).
"""

import hashlib
import re
import secrets
from datetime import datetime, timedelta

from fastapi import APIRouter, status
from pydantic import BaseModel, Field, field_validator
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.core import toolkit
from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.modules.auth import repository as users
from app.modules.auth.deps import CurrentUser
from app.modules.auth.models import User
from app.modules.auth.schemas import TokenOut, normalise_phone
from app.modules.auth.security import hash_password
from app.modules.auth.service import ACCOUNT_EXISTS, issue_token
from app.modules.invites.models import MechanicInvite
from app.modules.mechanics import repository, service
from app.modules.mechanics.models import Mechanic, MechanicService, Neighbourhood
from app.modules.mechanics.schemas import AdminMechanicOut
from app.modules.staff.rbac import WRITE, require_staff

# Owners and Reviewers only: a Viewer can only look, and removed staff are refused at once
# (D-016, review of #227).
admin = APIRouter(
    prefix="/admin", tags=["admin"], responses=ERRORS, dependencies=[require_staff(*WRITE)]
)
public = APIRouter(prefix="/auth/invites", tags=["auth"], responses=ERRORS)

VALID_FOR = timedelta(days=7)
ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"  # no 0/O, 1/I/L: read off a phone screen
CODE_LEN = 12  # about 59 bits, shown as XXXX-XXXX-XXXX
GHANA_MOBILE = re.compile(r"^\+233\d{9}$")


class NewMechanicIn(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    owner_name: str = Field(min_length=1, max_length=120)
    owner_phone: str = Field(examples=["+233200000099"])
    neighbourhood: str
    service_radius_km: float = Field(ge=1, le=50)
    services: list[str] = Field(min_length=1)
    references: str | None = Field(None, max_length=500)

    @field_validator("name", "owner_name", "references", mode="before")
    @classmethod
    def _strip(cls, v):
        return v.strip() or None if isinstance(v, str) else v

    @field_validator("owner_phone")
    @classmethod
    def _ghana_mobile(cls, v: str) -> str:
        v = normalise_phone(v)
        if not GHANA_MOBILE.match(v):
            raise ValueError("owner_phone: use a Ghana mobile number, e.g. 024 123 4567")
        return v


class InviteOut(BaseModel):
    code: str = Field(examples=["K7QM-2XWD-9HNP"], description="Shown once; only a hash is kept")
    expires_at: datetime
    sms_sent: bool = Field(description="False if the toolkit is off or the SMS failed")


class NewMechanicOut(BaseModel):
    mechanic: AdminMechanicOut
    invite: InviteOut


class CodeIn(BaseModel):
    code: str = Field(min_length=1, max_length=40)


class AcceptIn(CodeIn):
    password: str = Field(min_length=8, max_length=128)


class InviteCheckOut(BaseModel):
    mechanic_name: str
    owner_name: str
    phone: str
    expires_at: datetime


def _hash(code: str) -> str:
    """Case, spaces and dashes don't matter when the code is typed."""
    clean = re.sub(r"[\s-]", "", code).upper()
    return hashlib.sha256(clean.encode()).hexdigest()


def _invite(db: Session, m: Mechanic, now: datetime) -> InviteOut:
    """New code for `m`, cancelling older ones, and the SMS that carries it. Caller commits
    first-time listings; this commits so the code is valid before the text goes out."""
    db.execute(
        update(MechanicInvite)
        .where(
            MechanicInvite.mechanic_id == m.id,
            MechanicInvite.used_at.is_(None),
            MechanicInvite.cancelled_at.is_(None),
        )
        .values(cancelled_at=now)
    )
    raw = "".join(secrets.choice(ALPHABET) for _ in range(CODE_LEN))
    code = "-".join(raw[i : i + 4] for i in range(0, CODE_LEN, 4))
    expires = now + VALID_FOR
    db.add(MechanicInvite(mechanic_id=m.id, code_hash=_hash(raw), expires_at=expires))
    db.commit()
    # Sent inline so `sms_sent` is the real result; send_sms never raises (10 s timeout).
    sent = toolkit.send_sms(
        m.owner_phone,
        f"AutoCare: {m.owner_name[:20]}, {m.name[:30]} is listed. Enter code {code} "
        "in the AutoCare Mechanic app to set a password. 7 days.",
    )
    return InviteOut(code=code, expires_at=expires, sms_sent=sent)


def _next_id(db: Session) -> str:
    nums = [int(i[1:]) for i in db.scalars(select(Mechanic.id)) if re.fullmatch(r"M\d+", i)]
    return f"M{max(nums, default=0) + 1:02d}"


@admin.post("/mechanics", status_code=status.HTTP_201_CREATED)
def add_mechanic(body: NewMechanicIn, user: CurrentUser, db: DbSession, now: Now) -> NewMechanicOut:
    """US-28 · H6, H6s. Creates an unpublished, `pending` listing at the neighbourhood's
    centre with every service `self_reported`, and texts the owner a one-time code (7 days).
    The code is also returned once, so the admin can pass it on if the SMS doesn't arrive.
    400 `unknown_neighbourhood` or `unknown_category`; 409 `account_exists` if the owner's
    phone already has an account."""
    area = db.get(Neighbourhood, body.neighbourhood)
    if area is None:
        raise ApiError(400, "unknown_neighbourhood", f"Unknown neighbourhood: {body.neighbourhood}")
    unknown = sorted(set(body.services) - repository.category_ids(db))
    if unknown:
        raise ApiError(
            400, "unknown_category", f"Unknown service category: {', '.join(unknown)}", unknown
        )
    if users.get_by_phone(db, body.owner_phone):
        raise ApiError(409, "account_exists", ACCOUNT_EXISTS["phone"], {"field": "owner_phone"})
    m = Mechanic(
        id=_next_id(db),
        name=body.name,
        is_demo=False,
        published=False,
        neighbourhood=area.name,
        lat=area.lat,
        lng=area.lng,
        service_radius_km=body.service_radius_km,
        assessment_status="pending",
        contact_mode="phone",
        owner_name=body.owner_name,
        owner_phone=body.owner_phone,
        owner_references=body.references,
        services=[
            MechanicService(category_id=c, verification="self_reported")
            for c in dict.fromkeys(body.services)
        ],
    )
    db.add(m)
    db.flush()  # the invite has no relationship to m, so insert m first (autoflush is off)
    repository.log_change(db, m.id, "created", None, m.name, user.id, now)
    invite = _invite(db, m, now)
    return NewMechanicOut(mechanic=service.admin_get(db, m.id, now=now), invite=invite)


@admin.post("/mechanics/{mechanic_id}/invite", status_code=status.HTTP_201_CREATED)
def new_invite(mechanic_id: str, db: DbSession, now: Now) -> InviteOut:
    """H6s: for a lost or expired code. Cancels older codes and texts a new one. 404; 400
    `no_owner_phone` for listings that weren't added with an owner; 409 `account_exists` once
    the owner has set a password (they should log in instead)."""
    m = db.get(Mechanic, mechanic_id)
    if m is None:
        raise ApiError(404, "not_found", "Mechanic not found")
    if not m.owner_phone:
        raise ApiError(400, "no_owner_phone", "This listing has no owner phone to invite")
    if m.user_id:
        raise ApiError(409, "account_exists", "The owner has already set a password")
    return _invite(db, m, now)


def _open_invite(db: Session, code: str, now: datetime) -> tuple[MechanicInvite, Mechanic]:
    inv = db.scalar(select(MechanicInvite).where(MechanicInvite.code_hash == _hash(code)))
    if inv is None:
        raise ApiError(404, "not_found", "That code isn't right. Check the SMS and try again.")
    if inv.used_at or inv.cancelled_at or inv.expires_at <= now:
        raise ApiError(410, "invite_expired", "This code has expired. Ask Nkenten for a new one.")
    return inv, db.get(Mechanic, inv.mechanic_id)


@public.post("/check")
def check_invite(body: CodeIn, db: DbSession, now: Now) -> InviteCheckOut:
    """M0: greet the owner by name before they choose a password. 404 `not_found` (wrong
    code), 410 `invite_expired` (used, replaced by a newer code, or past `expires_at`)."""
    inv, m = _open_invite(db, body.code, now)
    return InviteCheckOut(
        mechanic_name=m.name,
        owner_name=m.owner_name,
        phone=m.owner_phone,
        expires_at=inv.expires_at,
    )


@public.post("/accept", status_code=status.HTTP_201_CREATED)
def accept_invite(body: AcceptIn, db: DbSession, now: Now) -> TokenOut:
    """M0: creates the owner's `mechanic` account, links it to the listing, uses up the code
    and logs them in. The listing stays unpublished until an admin assesses a service (H6).
    Later they log in with `POST /auth/login` and their phone. 404 · 410 · 409
    `account_exists` (the phone now belongs to another account) · 422 (password under 8)."""
    inv, m = _open_invite(db, body.code, now)
    if users.get_by_phone(db, m.owner_phone):
        raise ApiError(409, "account_exists", ACCOUNT_EXISTS["phone"], {"field": "phone"})
    # Claim the code first: of two simultaneous accepts only one changes the row, and the
    # other gets a clean 410 instead of failing on the unique phone (review of #209).
    claimed = db.execute(
        update(MechanicInvite)
        .where(MechanicInvite.id == inv.id, MechanicInvite.used_at.is_(None))
        .values(used_at=now)
    ).rowcount
    if not claimed:
        raise ApiError(410, "invite_expired", "This code has expired. Ask Nkenten for a new one.")
    owner = User(
        full_name=m.owner_name,
        phone=m.owner_phone,
        password_hash=hash_password(body.password),
        role="mechanic",
    )
    db.add(owner)
    db.flush()
    m.user_id = owner.id
    repository.log_change(db, m.id, "user_id", None, owner.id, owner.id, now)
    db.commit()
    return issue_token(owner)
