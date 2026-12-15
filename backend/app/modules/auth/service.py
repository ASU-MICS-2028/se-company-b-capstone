import hashlib
import secrets
from datetime import UTC, datetime, timedelta

from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, object_session

from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.auth import repository
from app.modules.auth.models import RefreshToken, User
from app.modules.auth.schemas import (
    LoginRequest,
    RegisterRequest,
    TokenOut,
    UserOut,
    normalise_phone,
)
from app.modules.auth.security import DUMMY_HASH, create_token, hash_password, verify_password
from app.modules.staff import rbac

ACCOUNT_EXISTS = {
    "email": "An account with this email exists",  # US-01 wording
    "phone": "An account with this phone number exists",
}
INVALID_MESSAGE = "Incorrect email, phone number or password"  # same for unknown login


def issue_token(
    user: User, family: str | None = None, *, staff_role: str | None = None
) -> TokenOut:
    """Access token plus a new refresh token, stored (hashed) in the user's session.
    `staff_role` is the console role for admins (#226); it's keyword-only, so it can never
    be mistaken for the refresh token `family`."""
    s = get_settings()
    token = create_token(user.id, user.role, s.secret_key, s.token_ttl_minutes * 60)
    refresh = secrets.token_urlsafe(32)
    db = object_session(user)
    db.add(
        RefreshToken(
            user_id=user.id,
            token_hash=_hash(refresh),
            family=family or secrets.token_hex(16),
            expires_at=datetime.now(UTC) + timedelta(days=s.refresh_ttl_days),
        )
    )
    db.commit()
    return TokenOut(
        access_token=token,
        expires_in=s.token_ttl_minutes * 60,
        refresh_token=refresh,
        user=UserOut.model_validate(user, from_attributes=True).model_copy(
            update={"staff_role": staff_role}
        ),
    )


def _hash(refresh: str) -> str:
    return hashlib.sha256(refresh.encode()).hexdigest()


REFRESH_INVALID = "Sign in again to continue"


def refresh(db: Session, raw: str) -> TokenOut:
    """Swap a refresh token for a new pair. The old one is claimed with one conditional
    UPDATE, so two uses can't both succeed. A reused (already revoked) token revokes its
    whole family: either the app misbehaved or someone else holds a copy."""
    now = datetime.now(UTC)
    row = db.scalar(select(RefreshToken).where(RefreshToken.token_hash == _hash(raw)))
    if row is None or row.expires_at <= now:
        raise ApiError(401, "invalid_refresh_token", REFRESH_INVALID)
    claimed = db.execute(
        update(RefreshToken)
        .where(RefreshToken.id == row.id, RefreshToken.revoked_at.is_(None))
        .values(revoked_at=now)
    ).rowcount
    if not claimed:
        _revoke_family(db, row.family, now)
        db.commit()
        raise ApiError(401, "invalid_refresh_token", REFRESH_INVALID)
    db.commit()
    user = repository.get(db, row.user_id)
    staff = rbac.staff_role_of(db, user)
    if user.role == "admin" and staff is None:  # access removed by an Owner (#226)
        _revoke_family(db, row.family, now)
        db.commit()
        raise ApiError(401, "invalid_refresh_token", REFRESH_INVALID)
    return issue_token(user, family=row.family, staff_role=staff)


def logout(db: Session, raw: str) -> None:
    """Revoke this device's sign-in. Unknown tokens are ignored, so the answer is always 204."""
    row = db.scalar(select(RefreshToken).where(RefreshToken.token_hash == _hash(raw)))
    if row:
        _revoke_family(db, row.family, datetime.now(UTC))
        db.commit()


def _revoke_family(db: Session, family: str, now: datetime) -> None:
    db.execute(
        update(RefreshToken)
        .where(RefreshToken.family == family, RefreshToken.revoked_at.is_(None))
        .values(revoked_at=now)
    )


def register(
    db: Session, body: RegisterRequest, role: str = "driver", now: datetime | None = None
) -> TokenOut:
    """Self sign-up always creates a driver; other roles come from create_user (CLI)."""
    if body.email and repository.get_by_email(db, body.email):
        raise ApiError(409, "account_exists", ACCOUNT_EXISTS["email"], {"field": "email"})
    if body.phone and repository.get_by_phone(db, body.phone):
        raise ApiError(409, "account_exists", ACCOUNT_EXISTS["phone"], {"field": "phone"})
    user = User(
        full_name=body.full_name,
        email=body.email,
        phone=body.phone,
        password_hash=hash_password(body.password),
        role=role,
        last_sign_in_at=now,
    )
    try:
        repository.add(db, user)
    except IntegrityError:  # lost a race with a concurrent sign-up
        db.rollback()
        if body.phone and (not body.email or repository.get_by_phone(db, body.phone)):
            field = "phone"
        else:
            field = "email"
        raise ApiError(409, "account_exists", ACCOUNT_EXISTS[field], {"field": field}) from None
    return issue_token(user)


def login(db: Session, body: LoginRequest, now: datetime | None = None) -> TokenOut:
    login_id = body.login.strip()
    if "@" in login_id:
        user = repository.get_by_email(db, login_id.lower())
    else:  # phone: +233..., 00233... or a local Ghana number 024...
        user = repository.get_by_phone(db, normalise_phone(login_id))
    if not verify_password(body.password, user.password_hash if user else DUMMY_HASH) or not user:
        raise ApiError(401, "invalid_credentials", INVALID_MESSAGE)
    staff = rbac.staff_role_of(db, user)
    if user.role == "admin" and staff is None:  # access removed by an Owner (#226)
        raise ApiError(401, "invalid_credentials", INVALID_MESSAGE)
    if now is not None:
        user.last_sign_in_at = now  # #226: latest sign-in only, no history
        db.commit()
    return issue_token(user, staff_role=staff)
