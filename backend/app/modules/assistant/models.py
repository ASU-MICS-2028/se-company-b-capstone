from datetime import datetime

from sqlalchemy import ForeignKey, Index
from sqlalchemy.orm import Mapped, mapped_column

from app.core.db import Base, UTCDateTime


class AssistantUse(Base):
    """One answered assistant message, for the daily cap per driver (review of #236).
    Only who and when: no text, photo, audio or location. Rows older than a day are
    deleted on the driver's next message, and with the account."""

    __tablename__ = "assistant_uses"
    __table_args__ = (Index("ix_assistant_uses_user_at", "user_id", "created_at"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id", ondelete="CASCADE"))
    created_at: Mapped[datetime] = mapped_column(UTCDateTime)
