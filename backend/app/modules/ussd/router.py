"""AutoCare's endpoint on the shared USSD gateway (https://ussd.mesorablocks.online).

The gateway signs each request with our app secret; anything unsigned, wrongly signed or
older than five minutes gets 401. The phone number is never logged (MT-15). It is stored
only when the caller sends a request to a real mechanic, so the mechanic can call back,
and blanked 30 days after the request is closed (`retention.py`, NFR-06).
"""

import hashlib
import hmac
import time
from datetime import datetime, timedelta
from typing import Annotated

from fastapi import APIRouter, BackgroundTasks, Depends, Header, Request
from pydantic import BaseModel
from sqlalchemy import func, select, update
from sqlalchemy.exc import IntegrityError

from app.core import toolkit
from app.core.clock import Now
from app.core.config import get_settings
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.modules.auth.models import User
from app.modules.job_requests.models import JobRequest
from app.modules.mechanics import repository, service
from app.modules.mechanics.models import Mechanic
from app.modules.ussd import menu
from app.modules.ussd.models import USSD_NOTE, UssdPick

router = APIRouter(tags=["ussd"], responses=ERRORS)

MAX_AGE_S = 300
DAILY_SENDS = 3  # real sends per caller number in 24 h: the toolkit allows 50 SMS a day (#214)
EXPIRED = "This session has expired, so nothing was sent. Please dial again."


class UssdIn(BaseModel):
    session_id: str
    phone: str = ""
    network: str = ""
    input: str = ""
    path: list[str] = []
    simulated: bool = False


class UssdOut(BaseModel):
    message: str
    end: bool


async def _raw_body(request: Request) -> bytes:
    return await request.body()


def _verify(raw: bytes, timestamp: str | None, signature: str | None) -> None:
    secret = get_settings().ussd_gateway_secret
    if not secret:
        raise ApiError(503, "ussd_disabled", "USSD is not configured on this server")
    if not timestamp or not signature or not timestamp.isdigit():
        raise ApiError(401, "invalid_signature", "Missing gateway signature")
    if abs(time.time() - int(timestamp)) > MAX_AGE_S:
        raise ApiError(401, "invalid_signature", "Gateway signature has expired")
    expected = hmac.new(secret.encode(), timestamp.encode() + b"." + raw, hashlib.sha256)
    if not hmac.compare_digest(expected.hexdigest(), signature):
        raise ApiError(401, "invalid_signature", "Gateway signature does not match")


def _time_ago(reported_at: datetime | None, now: datetime) -> str | None:
    if reported_at is None:
        return None
    minutes = int((now - reported_at).total_seconds() // 60)
    if minutes < 1:
        return "just now"
    if minutes < 60:
        return f"{minutes} min ago"
    hours = minutes // 60
    if hours < 48:
        return f"{hours} h ago"
    return f"{hours // 24} days ago"


@router.post("/ussd")
def ussd(
    db: DbSession,
    now: Now,
    background: BackgroundTasks,
    raw: Annotated[bytes, Depends(_raw_body)],
    x_ussd_timestamp: Annotated[str | None, Header()] = None,
    x_ussd_signature: Annotated[str | None, Header()] = None,
) -> UssdOut:
    """US-22: pick a problem and an area, see up to three checked mechanics nearby, open one,
    and send them the request. It lands in the mechanic app (M4); the mechanic gets an SMS if
    their listing has an account, and the caller gets one naming the mechanic. Called only by
    the shared USSD gateway, which signs each request (`X-USSD-Timestamp`,
    `X-USSD-Signature`). Demo garages and simulator sessions never text anyone (D-007)."""
    _verify(raw, x_ussd_timestamp, x_ussd_signature)
    body = UssdIn.model_validate_json(raw)
    demo_mode = get_settings().demo_mode

    def find(service_id: str, area: str) -> tuple[int, list[menu.Found], str | None]:
        for radius in (10, 20, 40):  # US-10: widen until someone is found
            res = service.search(
                db,
                service=service_id,
                neighbourhood=area,
                lat=None,
                lng=None,
                radius_km=radius,
                include_unavailable=False,
                now=now,
                demo_mode=demo_mode,
            )
            if res.assessed:
                found = [
                    menu.Found(
                        id=m.id,
                        name=m.name,
                        neighbourhood=m.neighbourhood,
                        distance_km=m.distance_km,
                        availability=m.availability.status,
                        reported_ago=_time_ago(m.availability.reported_at, now),
                        assessed_on=f"{m.assessed_on:%d %b %Y}" if m.assessed_on else None,
                        is_demo=m.is_demo,
                    )
                    for m in res.assessed
                ]
                return radius, found, None
        return 40, [], res.message

    def shown(m: menu.Found) -> str:
        # A session only moves forward, so a second details call is a gateway retry: keep
        # the first mechanic. No read before the insert: the primary key decides who saved
        # first, so overlapping calls can't both insert, and the loser reads the winner's row.
        db.add(UssdPick(session_id=body.session_id, mechanic_id=m.id, created_at=now))
        try:
            db.commit()
        except IntegrityError:
            db.rollback()
        return db.get(UssdPick, body.session_id).mechanic_id

    def picked() -> tuple[UssdPick | None, Mechanic | None]:
        pick = db.get(UssdPick, body.session_id)
        return pick, db.get(Mechanic, pick.mechanic_id) if pick else None

    def confirm() -> tuple[str, bool]:
        _, m = picked()
        return (menu.confirm_text(m.name, m.is_demo), False) if m else (EXPIRED, True)

    def send(title: str, area: str) -> str:
        pick, m = picked()
        if m is None:
            return EXPIRED
        if body.simulated and not m.is_demo:
            return "Simulator: requests go to demo garages only. Nothing was sent."
        phone = None if m.is_demo else _e164(body.phone)
        if not m.is_demo and phone is None:
            return "We could not read your number, so nothing was sent. Please dial again."
        # ponytail: two sessions from one caller sending at the same instant can both pass;
        # fine for a flood guard, lock per number if it ever needs to be exact.
        if phone and pick.sent_at is None and _sent_today(db, phone, now) >= DAILY_SENDS:
            return f"You've sent {DAILY_SENDS} requests today. Please try again tomorrow."
        # One conditional UPDATE claims the session: a retry or a concurrent duplicate finds
        # sent_at already set and sends nothing. The claim and the request commit together.
        claimed = db.execute(
            update(UssdPick)
            .where(UssdPick.session_id == body.session_id, UssdPick.sent_at.is_(None))
            .values(sent_at=now)
        ).rowcount
        if claimed:
            db.add(
                JobRequest(
                    mechanic_id=m.id,
                    source="driver",
                    title=title,
                    neighbourhood=area,
                    note=USSD_NOTE,
                    driver_name="USSD caller",
                    driver_phone=phone,
                    is_demo=m.is_demo,
                    created_at=now,
                )
            )
        db.commit()
        name = menu.short(m.name)
        if m.is_demo:
            return f"Request sent to {name}.\nDemo garage: no call or SMS is sent."
        if claimed:
            _text_both(db, background, m, title, area, phone)
        return f"Request sent to {name}.\nYou will get an SMS when they accept."

    areas = [n.name for n in repository.list_neighbourhoods(db)]
    message, end = menu.screen(body.path, areas, find, shown, confirm, send)
    return UssdOut(message=message, end=end)


def _sent_today(db, phone: str, now: datetime) -> int:
    return db.scalar(
        select(func.count())
        .select_from(JobRequest)
        .where(
            JobRequest.note == USSD_NOTE,
            JobRequest.driver_phone == phone,
            JobRequest.created_at > now - timedelta(hours=24),
        )
    )


def _e164(phone: str) -> str | None:
    """The gateway sends "233200000000"; the rest of the API stores "+233200000000"."""
    digits = phone.lstrip("+")
    return f"+{digits}" if digits.isdigit() else None


def _text_both(
    db, background: BackgroundTasks, m: Mechanic, title: str, area: str, phone: str | None
) -> None:
    owner = db.get(User, m.user_id) if m.user_id else None
    if owner and owner.phone:
        background.add_task(
            toolkit.send_sms,
            owner.phone,
            f"AutoCare: new request by USSD, {title} in {area}. "
            "Open AutoCare Mechanic to accept or decline.",
        )
    if phone:
        background.add_task(
            toolkit.send_sms,
            phone,
            f"AutoCare: your request ({title}) went to {m.name[:60]}. "
            "We will text you when they accept.",
        )
