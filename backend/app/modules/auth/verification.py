"""One-time codes by SMS or email: confirm a new account, or reset a password.

6 digits, valid 10 minutes, 5 wrong tries per code. A new code waits 60 s after the last one
and at most 5 go out per hour per user and purpose. SMS codes for all users together stop at
CODE_SMS_DAILY_LIMIT a day, leaving the rest of the toolkit's 50 texts for job requests. Only
an HMAC (keyed with SECRET_KEY) of each code is stored.
"""

import hashlib
import hmac
import logging
import secrets
from datetime import datetime, timedelta

from fastapi import BackgroundTasks
from sqlalchemy import func, select, update
from sqlalchemy.orm import Session

from app.core import mailer, toolkit
from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.auth.models import User, VerificationCode

log = logging.getLogger(__name__)

TTL = timedelta(minutes=10)
MAX_ATTEMPTS = 5
RESEND_AFTER = timedelta(seconds=60)
PER_HOUR = 5
DAY = timedelta(days=1)

TEXT = {
    "verify": "AutoCare: your sign-up code is {code}. It expires in 10 minutes. "
    "Never share it with anyone.",
    "reset": "AutoCare: your password reset code is {code}. It expires in 10 minutes. "
    "If you didn't ask for it, ignore this message.",
}
SUBJECT = {"verify": "Your AutoCare sign-up code", "reset": "Your AutoCare password reset code"}


def channel(user: User) -> tuple[str, str]:
    """Phone first (SMS works for everyone in Ghana), email otherwise."""
    return ("sms", user.phone) if user.phone else ("email", user.email)


def available(kind: str) -> bool:
    """Can a code actually reach someone? On a developer laptop (APP_ENV=dev) codes are
    logged instead, so sign-up works without toolkit or SMTP keys."""
    configured = toolkit.enabled() if kind == "sms" else mailer.enabled()
    return configured or get_settings().app_env == "dev"


def sms_budget_left(db: Session, now: datetime) -> bool:
    """Under the day's SMS code limit? Counts the last 24 hours, all users and purposes."""
    sent = db.scalar(
        select(func.count())
        .select_from(VerificationCode)
        .where(VerificationCode.channel == "sms", VerificationCode.created_at > now - DAY)
    )
    return sent < get_settings().code_sms_daily_limit


def can_send(db: Session, kind: str, now: datetime) -> bool:
    return available(kind) and (kind != "sms" or sms_budget_left(db, now))


def mask(kind: str, target: str) -> str:
    """'+233241234567' -> '+233 •••• 4567'; 'ama@example.com' -> 'a•••@example.com'."""
    if kind == "sms":
        return f"{target[:4]} •••• {target[-4:]}"
    name, _, domain = target.partition("@")
    return f"{name[:1]}•••@{domain}"


def _hash(user_id: int, purpose: str, code: str) -> str:
    key = get_settings().secret_key.encode()
    return hmac.new(key, f"{user_id}:{purpose}:{code}".encode(), hashlib.sha256).hexdigest()


def deliver(kind: str, target: str, purpose: str, code: str) -> None:
    """Runs after the response. Tests replace it to read the code."""
    text = TEXT[purpose].format(code=code)
    if kind == "sms" and toolkit.enabled():
        toolkit.send_sms(target, text)
    elif kind == "email" and mailer.enabled():
        mailer.send(target, SUBJECT[purpose], text)
    elif get_settings().app_env == "dev":
        log.warning("DEV ONLY, no %s provider: %s code for %s is %s", kind, purpose, target, code)


def issue(
    db: Session, user: User, purpose: str, now: datetime, background: BackgroundTasks
) -> tuple[str, str]:
    """Make and send a new code; returns (channel, masked target). 429 `too_many_codes` with
    `details.retry_after` seconds when sent too recently or too often."""
    kind, target = channel(user)
    if not available(kind):
        raise ApiError(503, f"{kind}_unavailable", "We can't send codes right now")
    sent = select(VerificationCode).where(
        VerificationCode.user_id == user.id, VerificationCode.purpose == purpose
    )
    last = db.scalar(sent.order_by(VerificationCode.created_at.desc()))
    if last and now - last.created_at < RESEND_AFTER:
        wait = int((RESEND_AFTER - (now - last.created_at)).total_seconds()) + 1
        raise ApiError(
            429, "too_many_codes", f"Wait {wait} s for a new code", {"retry_after": wait}
        )
    recent = db.scalar(
        select(func.count()).select_from(
            sent.where(VerificationCode.created_at > now - timedelta(hours=1)).subquery()
        )
    )
    if recent >= PER_HOUR:
        raise ApiError(
            429, "too_many_codes", "Too many codes. Try again in an hour", {"retry_after": 3600}
        )
    if kind == "sms" and not sms_budget_left(db, now):
        raise ApiError(
            429, "too_many_codes", "We can't send more codes today", {"retry_after": 3600}
        )
    db.execute(  # only the newest code works
        update(VerificationCode)
        .where(
            VerificationCode.user_id == user.id,
            VerificationCode.purpose == purpose,
            VerificationCode.used_at.is_(None),
        )
        .values(used_at=now)
    )
    code = f"{secrets.randbelow(10**6):06d}"
    db.add(
        VerificationCode(
            user_id=user.id,
            purpose=purpose,
            channel=kind,
            code_hash=_hash(user.id, purpose, code),
            expires_at=now + TTL,
            created_at=now,
        )
    )
    db.commit()
    background.add_task(deliver, kind, target, purpose, code)
    return kind, mask(kind, target)


def check(db: Session, user: User, purpose: str, code: str, now: datetime) -> None:
    """Use up the newest code if it matches. 400 `invalid_code` (wrong, tries left) or 410
    `code_expired` (none, used, past 10 minutes or out of tries)."""
    row = db.scalar(
        select(VerificationCode)
        .where(
            VerificationCode.user_id == user.id,
            VerificationCode.purpose == purpose,
            VerificationCode.used_at.is_(None),
        )
        .order_by(VerificationCode.created_at.desc())
    )
    if row is None or row.expires_at <= now or row.attempts >= MAX_ATTEMPTS:
        raise ApiError(410, "code_expired", "This code has expired. Ask for a new one")
    if not hmac.compare_digest(row.code_hash, _hash(user.id, purpose, code.strip())):
        row.attempts += 1
        db.commit()
        left = MAX_ATTEMPTS - row.attempts
        if left == 0:
            raise ApiError(410, "code_expired", "Too many wrong codes. Ask for a new one")
        raise ApiError(400, "invalid_code", "That code isn't right", {"tries_left": left})
    row.used_at = now
