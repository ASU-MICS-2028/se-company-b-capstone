from datetime import datetime

from sqlalchemy import ForeignKey, String, func
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base, UTCDateTime

USSD_NOTE = "Sent by USSD"  # marks job requests sent from USSD


class UssdPick(Base):
    """The mechanic a USSD session last opened, so "Send" goes to the one the caller saw even
    if the search reorders (review of #208). `sent_at` is claimed with one conditional UPDATE,
    so retries of the same session send once, and separate sessions are never merged."""

    __tablename__ = "ussd_picks"

    session_id: Mapped[str] = mapped_column(String(100), primary_key=True)
    mechanic_id: Mapped[str] = mapped_column(ForeignKey("mechanics.id", ondelete="CASCADE"))
    sent_at: Mapped[datetime | None] = mapped_column(UTCDateTime)
    created_at: Mapped[datetime] = mapped_column(UTCDateTime, server_default=func.now())
