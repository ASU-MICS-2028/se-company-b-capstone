"""Driver deletion and recovery. Account changes and cascades commit together."""

import asyncio
import logging
from datetime import UTC, datetime, timedelta
from uuid import uuid4

from sqlalchemy import delete, select, update
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session
from starlette.concurrency import run_in_threadpool

from app.core import toolkit
from app.core.db import SessionLocal
from app.core.errors import ApiError
from app.modules.auth.models import RefreshToken, User
from app.modules.auth.schemas import DeleteAccountOut, DeleteAccountRequest
from app.modules.auth.security import verify_password
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics.models import Complaint, Mechanic, MechanicChange
from app.modules.vehicles.models import Vehicle

log = logging.getLogger(__name__)
GRACE_PERIOD = timedelta(days=30)
PURGE_INTERVAL_SECONDS = 60


def request_deletion(db: Session, user: User, body: DeleteAccountRequest) -> DeleteAccountOut:
    if user.role != "driver":
        raise ApiError(403, "forbidden", "Only drivers can delete their accounts here")
    if not verify_password(body.password, user.password_hash):
        raise ApiError(400, "incorrect_password", "Incorrect password")

    now = datetime.now(UTC)
    immediate = body.mode == "immediate"
    deadline = now if immediate else now + GRACE_PERIOD
    result = db.execute(
        update(User)
        .where(
            User.id == user.id,
            User.session_version == user.session_version,
            User.deletion_due_at.is_(None),
        )
        .values(deletion_due_at=deadline, session_version=uuid4().hex)
    )
    if not result.rowcount:
        raise ApiError(409, "account_changed", "The account changed. Sign in again")
    if immediate:
        _purge(db, User.id == user.id)
        return DeleteAccountOut(status="deleted")
    db.execute(delete(RefreshToken).where(RefreshToken.user_id == user.id))
    db.commit()
    return DeleteAccountOut(status="scheduled", deletion_due_at=deadline)


def restore(db: Session, user: User) -> bool:
    # The version check prevents a stale request from undoing a later deletion.
    result = db.execute(
        update(User)
        .where(
            User.id == user.id,
            User.session_version == user.session_version,
            User.deletion_due_at > datetime.now(UTC),
        )
        .values(deletion_due_at=None, session_version=uuid4().hex)
    )
    db.commit()
    return bool(result.rowcount)


def _purge(db: Session, condition) -> None:
    ids = select(User.id).where(condition)
    db.execute(
        update(MechanicChange)
        .where(MechanicChange.actor_id.in_(ids))
        .values(actor_id=None, actor_deleted=True, old_value=None, new_value=None)
    )
    db.execute(update(Complaint).where(Complaint.recorded_by.in_(ids)).values(recorded_by=None))
    db.execute(update(Mechanic).where(Mechanic.user_id.in_(ids)).values(user_id=None))
    # driver_name is NOT NULL, so it is blanked to "" (the mechanic app shows no name).
    db.execute(
        update(JobRequest)
        .where(JobRequest.driver_id.in_(ids))
        .values(driver_name="", driver_phone=None)
    )
    photo_keys = db.scalars(
        select(Vehicle.photo_key).where(Vehicle.owner_id.in_(ids), Vehicle.photo_key.is_not(None))
    ).all()
    # SQLite foreign keys cascade into vehicles, readings, service logs and snoozes.
    db.execute(delete(User).where(condition))
    db.commit()

    # Clean up storage after the database commit, as individual vehicle deletion does.
    for key in photo_keys:
        if key is not None:
            toolkit.delete_file(key)


def purge_expired(db: Session) -> None:
    condition = User.deletion_due_at <= datetime.now(UTC)
    if db.scalar(select(User.id).where(condition).limit(1)) is not None:
        _purge(db, condition)


def _purge_expired_accounts() -> None:
    with SessionLocal() as db:
        purge_expired(db)


async def purge_expired_accounts_periodically() -> None:
    while True:
        try:
            await run_in_threadpool(_purge_expired_accounts)
        except SQLAlchemyError:
            log.error("Could not purge expired driver accounts. Will retry")
        await asyncio.sleep(PURGE_INTERVAL_SECONDS)
