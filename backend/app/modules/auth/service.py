from datetime import datetime

from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.auth import repository
from app.modules.auth.models import User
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


def issue_token(user: User, staff_role: str | None = None) -> TokenOut:
    s = get_settings()
    token = create_token(user.id, user.role, s.secret_key, s.token_ttl_minutes * 60)
    out = UserOut.model_validate(user, from_attributes=True)
    out.staff_role = staff_role
    return TokenOut(access_token=token, expires_in=s.token_ttl_minutes * 60, user=out)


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
    return issue_token(user, staff)
