import hashlib
import logging
import secrets
from datetime import UTC, datetime, timedelta
from uuid import uuid4

from fastapi import BackgroundTasks
from sqlalchemy import select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session, object_session

from app import emails
from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.auth import deletion, repository, verification
from app.modules.auth.models import RefreshToken, User
from app.modules.auth.schemas import (
    CodeSentOut,
    LoginRequest,
    RegisterRequest,
    ResetIn,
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

log = logging.getLogger(__name__)


def issue_token(
    user: User, family: str | None = None, *, staff_role: str | None = None
) -> TokenOut:
    """Access token plus a new refresh token, stored (hashed) in the user's session.
    `staff_role` is the console role for admins (#226); it's keyword-only, so it can never
    be mistaken for the refresh token `family`."""
    s = get_settings()
    token = create_token(
        user.id, user.role, s.secret_key, s.token_ttl_minutes * 60, user.session_version
    )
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
    user = repository.get(db, row.user_id)
    if user is None or user.deletion_due_at is not None:
        raise ApiError(401, "invalid_refresh_token", REFRESH_INVALID)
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
    db: Session,
    body: RegisterRequest,
    role: str = "driver",
    *,
    verify_with: tuple[datetime, BackgroundTasks] | None = None,
) -> TokenOut:
    """Self sign-up always creates a driver; other roles come from create_user (CLI).

    With `verify_with` (the API's sign-up, REQUIRE_VERIFICATION on) the account starts
    unconfirmed and a code goes out by SMS, or by email when there's no phone. Sign-up is
    never refused for lack of a code: if that channel can't send here (no toolkit or SMTP,
    or today's SMS codes are used up) the account is created confirmed (US-01)."""
    deletion.purge_expired(db)
    verify = verify_with is not None and get_settings().require_verification
    if verify:
        kind = "sms" if body.phone else "email"
        if not verification.can_send(db, kind, verify_with[0]):
            log.warning("Sign-up without a code: %s can't send right now", kind)
            verify = False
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
        pending_verification=True if verify else None,
        last_sign_in_at=verify_with[0] if verify_with else None,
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
    if verify:
        now, background = verify_with
        verification.issue(db, user, "verify", now, background)
    return issue_token(user)


MAX_FAILED_LOGINS = 5
LOCKOUT = timedelta(minutes=5)


def find_by_login(db: Session, login_id: str) -> User | None:
    login_id = login_id.strip()
    if "@" in login_id:
        return repository.get_by_email(db, login_id.lower())
    # phone: +233..., 00233... or a local Ghana number 024...
    return repository.get_by_phone(db, normalise_phone(login_id))


def login(db: Session, body: LoginRequest, now: datetime) -> TokenOut:
    """5 wrong passwords in a row lock that account's sign-in for 5 minutes (429
    `too_many_attempts`), which stops password guessing. An unconfirmed account still gets
    tokens; the app then shows the code screen."""
    user = find_by_login(db, body.login)
    if user and user.locked_until and user.locked_until > now:
        wait = int((user.locked_until - now).total_seconds()) + 1
        raise ApiError(
            429,
            "too_many_attempts",
            "Too many wrong passwords. Try again in a few minutes or reset your password",
            {"retry_after": wait},
        )
    if not verify_password(body.password, user.password_hash if user else DUMMY_HASH) or not user:
        if user:
            user.failed_logins = (user.failed_logins or 0) + 1
            if user.failed_logins >= MAX_FAILED_LOGINS:
                user.failed_logins, user.locked_until = 0, now + LOCKOUT
            db.commit()
        raise ApiError(401, "invalid_credentials", INVALID_MESSAGE)
    if user.deletion_due_at is not None:
        if user.deletion_due_at <= datetime.now(UTC):
            raise ApiError(401, "invalid_credentials", INVALID_MESSAGE)
        if not body.restore_account:
            raise ApiError(
                409, "account_pending_deletion", "This account is scheduled for deletion"
            )
        if not deletion.restore(db, user):
            raise ApiError(401, "invalid_credentials", INVALID_MESSAGE)
    staff = rbac.staff_role_of(db, user)
    if user.role == "admin" and staff is None:  # access removed by an Owner (#226)
        raise ApiError(401, "invalid_credentials", INVALID_MESSAGE)
    user.failed_logins, user.locked_until = None, None
    user.last_sign_in_at = now  # #226: latest sign-in only, no history
    db.commit()
    return issue_token(user, staff_role=staff)


def send_code(db: Session, user: User, now: datetime, background: BackgroundTasks) -> CodeSentOut:
    if not user.pending_verification:
        raise ApiError(409, "already_verified", "This account is already confirmed")
    kind, masked = verification.issue(db, user, "verify", now, background)
    return CodeSentOut(channel=kind, sent_to=masked)


def confirm(
    db: Session, user: User, code: str, now: datetime, background: BackgroundTasks
) -> UserOut:
    """Confirms the account; an account with an email address also gets the welcome email."""
    if not user.pending_verification:
        raise ApiError(409, "already_verified", "This account is already confirmed")
    verification.check(db, user, "verify", code, now)
    user.pending_verification = None
    db.commit()
    if user.email:
        background.add_task(emails.send, user.email, "welcome", name=user.full_name)
    return UserOut.model_validate(user, from_attributes=True)


def forgot_password(db: Session, login_id: str, now: datetime, background: BackgroundTasks) -> None:
    """Sends a reset code if the account exists. The answer is the same either way, so this
    can't be used to find out who has an account; rate limits are applied silently too."""
    user = find_by_login(db, login_id)
    if user is None:
        return
    try:
        verification.issue(db, user, "reset", now, background)
    except ApiError:
        pass


def reset_password(
    db: Session, body: ResetIn, now: datetime, background: BackgroundTasks
) -> TokenOut:
    """Sets the new password, signs out every other device, unlocks sign-in, and logs in.
    Receiving the code also proves the phone or email, so the account counts as confirmed.
    An unknown login gets the same 400 as a wrong code."""
    user = find_by_login(db, body.login)
    if user is None:
        raise ApiError(400, "invalid_code", "That code isn't right")
    verification.check(db, user, "reset", body.code, now)
    user.password_hash = hash_password(body.password)
    user.pending_verification = user.failed_logins = user.locked_until = None
    user.session_version = uuid4().hex  # access tokens already issued stop working too
    db.execute(
        update(RefreshToken)
        .where(RefreshToken.user_id == user.id, RefreshToken.revoked_at.is_(None))
        .values(revoked_at=now)
    )
    db.commit()
    if user.email:  # always tell the owner, in case it wasn't them
        background.add_task(emails.send, user.email, "password_changed", when=now)
    return issue_token(user, staff_role=rbac.staff_role_of(db, user))
