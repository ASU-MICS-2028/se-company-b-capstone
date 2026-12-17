"""Push notification devices: the apps register their FCM token after sign-in and remove it
on sign-out. Any signed-in role."""

from typing import Literal

from fastapi import APIRouter, Response, status
from pydantic import BaseModel, Field
from sqlalchemy import delete, select

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS
from app.modules.auth.deps import CurrentUser
from app.modules.devices.models import Device

router = APIRouter(prefix="/me/devices", tags=["push notifications"], responses=ERRORS)


class DeviceIn(BaseModel):
    token: str = Field(min_length=1, max_length=512)
    platform: Literal["android", "ios"]
    app: Literal["driver", "mechanic"]


@router.post("", status_code=status.HTTP_204_NO_CONTENT)
def register(body: DeviceIn, user: CurrentUser, db: DbSession, now: Now) -> Response:
    """Save this phone's token for push notifications. Sending it again (after a token
    refresh, or another account signing in on the phone) updates it."""
    d = db.scalar(select(Device).where(Device.token == body.token))
    if d is None:
        d = Device(token=body.token)
        db.add(d)
    d.user_id, d.platform, d.app, d.updated_at = user.id, body.platform, body.app, now
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.delete("/{token}", status_code=status.HTTP_204_NO_CONTENT)
def unregister(token: str, user: CurrentUser, db: DbSession) -> Response:
    """Stop push notifications to this phone (on sign-out). Always 204."""
    db.execute(delete(Device).where(Device.token == token, Device.user_id == user.id))
    db.commit()
    return Response(status_code=status.HTTP_204_NO_CONTENT)
