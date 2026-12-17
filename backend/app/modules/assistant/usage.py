"""Anonymous usage counts for the admin page (GET /admin/assistant/usage). One row per
assistant message, with no user, text, media, location or time of day (NFR-06)."""

from collections import Counter
from datetime import datetime, timedelta

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.modules.assistant.models import AssistantEvent
from app.modules.assistant.schemas import TOPICS, AssistantUsage, UsageDay, UsageTotals

URGENCIES = ("none", "soon", "stop")


def record(db: Session, now: datetime, outcome: str, **fields) -> None:
    db.add(AssistantEvent(day=now.date(), outcome=outcome, **fields))
    db.commit()


def summary(db: Session, now: datetime, days: int) -> AssistantUsage:
    since = now.date() - timedelta(days=days - 1)
    # ponytail: aggregates in Python; a GROUP BY per breakdown if volumes ever grow.
    rows = db.scalars(select(AssistantEvent).where(AssistantEvent.day >= since)).all()
    ok = [r for r in rows if r.outcome == "ok"]
    per_day = Counter((r.day, r.outcome) for r in rows)
    outcomes = Counter(r.outcome for r in rows)
    latencies = [r.latency_ms for r in ok if r.latency_ms is not None]
    return AssistantUsage(
        days=days,
        since=since,
        totals=UsageTotals(
            messages=outcomes["ok"],
            errors=outcomes["error"],
            limited=outcomes["limited"],
            searched_mechanics=sum(r.searched for r in ok),
            needs_location=sum(r.needs_location for r in ok),
            avg_latency_ms=round(sum(latencies) / len(latencies)) if latencies else None,
        ),
        by_day=[
            UsageDay(
                date=d,
                messages=per_day[(d, "ok")],
                errors=per_day[(d, "error")],
                limited=per_day[(d, "limited")],
            )
            for d in (since + timedelta(days=i) for i in range(days))
        ],
        by_input={
            "text": sum(r.has_text for r in ok),
            "photo": sum(r.has_photo for r in ok),
            "sound": sum(r.has_sound for r in ok),
        },
        by_topic={t: sum(r.topic == t for r in ok) for t in TOPICS},
        by_urgency={u: sum(r.urgency == u for r in ok) for u in URGENCIES},
    )
