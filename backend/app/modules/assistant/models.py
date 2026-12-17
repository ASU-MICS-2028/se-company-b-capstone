from datetime import date, datetime

from sqlalchemy import Date, ForeignKey, Index, String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base, UTCDateTime, choice

# answered, Claude failed (503), or over the daily cap (429)
OUTCOMES = ("ok", "error", "limited")


class AssistantUse(Base):
    """One answered assistant message, for the daily cap per driver (review of #236).
    Only who and when: no text, photo, audio or location. Rows older than a day are
    deleted on the driver's next message, and with the account."""

    __tablename__ = "assistant_uses"
    __table_args__ = (Index("ix_assistant_uses_user_at", "user_id", "created_at"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    created_at: Mapped[datetime] = mapped_column(UTCDateTime)


class AssistantEvent(Base):
    """What kind of message the assistant got, for the admin usage page. Deliberately no
    user, text, photo, audio, location or time of day (NFR-06): only the day and a few
    labels, so a row can't be traced back to a driver."""

    __tablename__ = "assistant_events"

    id: Mapped[int] = mapped_column(primary_key=True)
    day: Mapped[date] = mapped_column(Date, index=True)
    outcome: Mapped[str] = mapped_column(choice("assistant_outcome", *OUTCOMES))
    has_text: Mapped[bool] = mapped_column(default=False)
    has_photo: Mapped[bool] = mapped_column(default=False)
    has_sound: Mapped[bool] = mapped_column(default=False)
    searched: Mapped[bool] = mapped_column(default=False)  # find_mechanics ran
    needs_location: Mapped[bool] = mapped_column(default=False)
    urgency: Mapped[str | None] = mapped_column(String(10))
    topic: Mapped[str | None] = mapped_column(String(20))
    latency_ms: Mapped[int | None]
