"""Staff accounts for the admin console (#226): issue, change role, remove, set password.

An Owner issues an account with a name, work email and role and gets a one-time code
(7 days, single use, only a hash stored). The new person enters it on "Set your password".
Codes only travel in request bodies, never in a URL path, so they never reach access logs.
"""

import hashlib
import re
import secrets
from datetime import datetime, timedelta
from typing import Annotated, Literal

from fastapi import APIRouter, Response, status
from pydantic import BaseModel, EmailStr, Field, field_validator
from sqlalchemy import select, update
from sqlalchemy.orm import Session

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.modules.auth import repository as users
from app.modules.auth.models import User
from app.modules.auth.schemas import TokenOut
from app.modules.auth.security import hash_password
from app.modules.auth.service import ACCOUNT_EXISTS, issue_token
from app.modules.staff.models import StaffInvite, StaffRole
from app.modules.staff.rbac import OWNER, require_staff, staff_role_of

StaffRoleName = Literal["owner", "reviewer", "viewer"]
CurrentOwner = Annotated[User, require_staff(*OWNER)]

admin = APIRouter(
    prefix="/admin/staff",
    tags=["admin: staff"],
    responses=ERRORS,
    dependencies=[require_staff(*OWNER)],
)
public = APIRouter(prefix="/auth/staff-invites", tags=["auth"], responses=ERRORS)

VALID_FOR = timedelta(days=7)
ALPHABET = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"  # no 0/O, 1/I/L
CODE_LEN = 12


class StaffIn(BaseModel):
    full_name: str = Field(min_length=1, max_length=120)
    email: EmailStr
    role: StaffRoleName

    @field_validator("full_name")
    @classmethod
    def _strip(cls, v: str) -> str:
        if not v.strip():
            raise ValueError("full_name is blank")
        return v.strip()

    @field_validator("email")
    @classmethod
    def _lower(cls, v: str) -> str:
        return v.lower()


class RolePatch(BaseModel):
    role: StaffRoleName


class StaffOut(BaseModel):
    id: int
    full_name: str
    email: str | None
    role: StaffRoleName | None = Field(description="null once access is removed")
    status: Literal["active", "invited", "removed"]
    last_sign_in_at: datetime | None


class StaffInviteOut(BaseModel):
    code: str = Field(examples=["K7QM-2XWD-9HNP"], description="Shown once; only a hash is kept")
    expires_at: datetime


class NewStaffOut(BaseModel):
    staff: StaffOut
    invite: StaffInviteOut


class CodeIn(BaseModel):
    code: str = Field(min_length=1, max_length=40)


class AcceptIn(CodeIn):
    password: str = Field(min_length=8, max_length=128)


class InviteCheckOut(BaseModel):
    full_name: str
    email: str | None
    role: StaffRoleName


def _hash(code: str) -> str:
    """Case, spaces and dashes don't matter when the code is typed."""
    return hashlib.sha256(re.sub(r"[\s-]", "", code).upper().encode()).hexdigest()


def _status(db: Session, u: User) -> str:
    row = db.get(StaffRole, u.id)
    if row is not None and row.removed_at:
        return "removed"
    invites = db.scalars(select(StaffInvite).where(StaffInvite.user_id == u.id)).all()
    if invites and not any(i.used_at for i in invites):
        return "invited"
    return "active"


def _out(db: Session, u: User) -> StaffOut:
    return StaffOut(
        id=u.id,
        full_name=u.full_name,
        email=u.email,
        role=staff_role_of(db, u),
        status=_status(db, u),
        last_sign_in_at=u.last_sign_in_at,
    )


def _staff(db: Session) -> list[User]:
    return list(db.scalars(select(User).where(User.role == "admin").order_by(User.id)))


def _active_owners(db: Session) -> list[int]:
    return [
        u.id for u in _staff(db) if staff_role_of(db, u) == "owner" and _status(db, u) == "active"
    ]


def _get(db: Session, user_id: int) -> User:
    u = db.get(User, user_id)
    if u is None or u.role != "admin":
        raise ApiError(404, "not_found", "Staff member not found")
    return u


def _role_row(db: Session, u: User) -> StaffRole:
    row = db.get(StaffRole, u.id)
    if row is None:  # an admin from before #226 is an owner
        row = StaffRole(user_id=u.id, role="owner")
        db.add(row)
    return row


def _new_code(db: Session, u: User, by: User, now: datetime) -> StaffInviteOut:
    db.execute(
        update(StaffInvite)
        .where(
            StaffInvite.user_id == u.id,
            StaffInvite.used_at.is_(None),
            StaffInvite.cancelled_at.is_(None),
        )
        .values(cancelled_at=now)
    )
    raw = "".join(secrets.choice(ALPHABET) for _ in range(CODE_LEN))
    expires = now + VALID_FOR
    db.add(StaffInvite(user_id=u.id, code_hash=_hash(raw), expires_at=expires, created_by=by.id))
    return StaffInviteOut(code="-".join(raw[i : i + 4] for i in (0, 4, 8)), expires_at=expires)


@admin.get("")
def list_staff(db: DbSession) -> list[StaffOut]:
    """Owner only. Everyone with console access, including invited and removed staff."""
    return [_out(db, u) for u in _staff(db)]


@admin.post("", status_code=status.HTTP_201_CREATED)
def issue_staff_account(body: StaffIn, owner: CurrentOwner, db: DbSession, now: Now) -> NewStaffOut:
    """Owner only. Creates the account and returns a one-time code (7 days) for them to set
    a password. 409 `account_exists` if the email already has an account."""
    if users.get_by_email(db, body.email):
        raise ApiError(409, "account_exists", ACCOUNT_EXISTS["email"], {"field": "email"})
    u = User(
        full_name=body.full_name,
        email=body.email,
        role="admin",
        password_hash=hash_password(secrets.token_urlsafe(32)),  # unusable until they accept
    )
    db.add(u)
    db.flush()
    db.add(StaffRole(user_id=u.id, role=body.role, granted_by=owner.id, granted_at=now))
    invite = _new_code(db, u, owner, now)
    db.commit()
    return NewStaffOut(staff=_out(db, u), invite=invite)


@admin.patch("/{user_id}")
def change_role(
    user_id: int, body: RolePatch, owner: CurrentOwner, db: DbSession, now: Now
) -> StaffOut:
    """Owner only. 409 `last_owner` if this would leave no active Owner."""
    u = _get(db, user_id)
    if _status(db, u) == "removed":
        raise ApiError(409, "staff_removed", "This person no longer has access")
    if body.role != "owner" and _active_owners(db) == [u.id]:
        raise ApiError(409, "last_owner", "Keep at least one Owner")
    row = _role_row(db, u)
    row.role, row.granted_by, row.granted_at = body.role, owner.id, now
    db.commit()
    return _out(db, u)


@admin.delete("/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
def remove_access(user_id: int, owner: CurrentOwner, db: DbSession, now: Now) -> Response:
    """Owner only. Access ends at once: every request checks the role. Unused codes are
    cancelled. 409 `cannot_remove_self` or `last_owner`."""
    u = _get(db, user_id)
    if u.id == owner.id:
        raise ApiError(409, "cannot_remove_self", "Ask another Owner to remove your access")
    if _active_owners(db) == [u.id]:
        raise ApiError(409, "last_owner", "Keep at least one Owner")
    row = _role_row(db, u)
    row.removed_at = row.removed_at or now
    db.execute(
        update(StaffInvite)
        .where(StaffInvite.user_id == u.id, StaffInvite.used_at.is_(None))
        .values(cancelled_at=now)
    )
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@admin.post("/{user_id}/invite", status_code=status.HTTP_201_CREATED)
def new_code(user_id: int, owner: CurrentOwner, db: DbSession, now: Now) -> StaffInviteOut:
    """Owner only, for a lost or expired code. Cancels older codes. 409 `account_active` once
    they have set a password, or `staff_removed`."""
    u = _get(db, user_id)
    state = _status(db, u)
    if state != "invited":
        code = "staff_removed" if state == "removed" else "account_active"
        raise ApiError(409, code, "Only people who haven't set a password yet need a code")
    invite = _new_code(db, u, owner, now)
    db.commit()
    return invite


def _open_invite(db: Session, code: str, now: datetime) -> StaffInvite:
    inv = db.scalar(select(StaffInvite).where(StaffInvite.code_hash == _hash(code)))
    if inv is None:
        raise ApiError(404, "not_found", "That code isn't right. Check it and try again.")
    if inv.used_at or inv.cancelled_at or inv.expires_at <= now:
        raise ApiError(410, "invite_expired", "This code has expired. Ask an Owner for a new one.")
    return inv


@public.post("/check")
def check_invite(body: CodeIn, db: DbSession, now: Now) -> InviteCheckOut:
    """ "Set your password" greets the person. 404 wrong code, 410 used, replaced or expired."""
    u = db.get(User, _open_invite(db, body.code, now).user_id)
    return InviteCheckOut(full_name=u.full_name, email=u.email, role=staff_role_of(db, u))


@public.post("/accept")
def accept_invite(body: AcceptIn, db: DbSession, now: Now) -> TokenOut:
    """Sets the password, uses up the code and signs them in. 404 · 410 · 422 (under 8)."""
    inv = _open_invite(db, body.code, now)
    # Single use even with two requests at once: only one UPDATE can match used_at IS NULL.
    claimed = db.execute(
        update(StaffInvite)
        .where(StaffInvite.id == inv.id, StaffInvite.used_at.is_(None))
        .values(used_at=now)
    )
    if claimed.rowcount != 1:
        db.rollback()
        raise ApiError(410, "invite_expired", "This code has expired. Ask an Owner for a new one.")
    u = db.get(User, inv.user_id)
    u.password_hash = hash_password(body.password)
    u.last_sign_in_at = now
    db.commit()
    return issue_token(u, staff_role=staff_role_of(db, u))
