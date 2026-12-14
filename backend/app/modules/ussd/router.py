"""AutoCare's endpoint on the shared USSD gateway (https://ussd.mesorablocks.online).

The gateway signs each request with our app secret; anything unsigned, wrongly signed or
older than five minutes gets 401. The phone number is not stored or logged (MT-15).
"""

import hashlib
import hmac
import time
from datetime import datetime
from typing import Annotated

from fastapi import APIRouter, Depends, Header, Request
from pydantic import BaseModel

from app.core.clock import Now
from app.core.config import get_settings
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.modules.mechanics import repository, service
from app.modules.ussd import menu

router = APIRouter(tags=["ussd"], responses=ERRORS)

MAX_AGE_S = 300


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
    raw: Annotated[bytes, Depends(_raw_body)],
    x_ussd_timestamp: Annotated[str | None, Header()] = None,
    x_ussd_signature: Annotated[str | None, Header()] = None,
) -> UssdOut:
    """US-22 (demo scope): pick a problem and an area, see up to three checked mechanics
    nearby, then one mechanic's details. Called only by the shared USSD gateway, which signs
    each request (`X-USSD-Timestamp`, `X-USSD-Signature`). No SMS is sent yet."""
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

    areas = [n.name for n in repository.list_neighbourhoods(db)]
    message, end = menu.screen(body.path, areas, find)
    return UssdOut(message=message, end=end)
