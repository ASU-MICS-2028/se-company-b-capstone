from datetime import datetime

from sqlalchemy import ForeignKey, String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base, UTCDateTime, choice

PLATFORMS = ("android", "ios")
APPS = ("driver", "mechanic")


class Device(Base):
    """A phone that gets push notifications: one Firebase Cloud Messaging token. A token
    belongs to one install, so signing in as someone else on the same phone moves it."""

    __tablename__ = "devices"

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"), index=True)
    token: Mapped[str] = mapped_column(String(512), unique=True)
    platform: Mapped[str] = mapped_column(choice("device_platform", *PLATFORMS))
    app: Mapped[str] = mapped_column(choice("device_app", *APPS))
    updated_at: Mapped[datetime] = mapped_column(UTCDateTime)
