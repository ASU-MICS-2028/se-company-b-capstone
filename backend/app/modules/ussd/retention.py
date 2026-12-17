"""How long USSD data is kept (NFR-06). USSD callers have no account, so account deletion
never reaches them: their number is blanked 30 days after the request is closed (accepted
or declined), and the session-to-mechanic rows are dropped after a day."""

import asyncio
import logging
from datetime import UTC, datetime, timedelta

from fastapi.concurrency import run_in_threadpool
from sqlalchemy import delete, update
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

from app.core.db import SessionLocal
from app.modules.job_requests.models import JobRequest
from app.modules.ussd.models import USSD_NOTE, UssdPick

log = logging.getLogger(__name__)
KEEP_PHONE = timedelta(days=30)
KEEP_PICKS = timedelta(days=1)
PURGE_INTERVAL_SECONDS = 3600


def purge(db: Session, now: datetime) -> None:
    db.execute(
        update(JobRequest)
        .where(
            JobRequest.note == USSD_NOTE,
            JobRequest.driver_phone.is_not(None),
            JobRequest.responded_at < now - KEEP_PHONE,
        )
        .values(driver_phone=None)
    )
    db.execute(delete(UssdPick).where(UssdPick.created_at < now - KEEP_PICKS))
    db.commit()


def _purge() -> None:
    with SessionLocal() as db:
        purge(db, datetime.now(UTC))


async def purge_periodically() -> None:
    while True:
        try:
            await run_in_threadpool(_purge)
        except SQLAlchemyError:
            log.error("Could not purge old USSD data. Will retry")
        await asyncio.sleep(PURGE_INTERVAL_SECONDS)
