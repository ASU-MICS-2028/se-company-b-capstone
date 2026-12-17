"""Data access for mechanic search, profiles and availability (#107). Services never build
queries (ADR-005, Repository)."""

from datetime import datetime

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session, selectinload

from app.modules.mechanics.models import (
    Mechanic,
    MechanicChange,
    MechanicService,
    Neighbourhood,
    ServiceCategory,
)


def list_categories(db: Session) -> list[ServiceCategory]:
    return list(db.scalars(select(ServiceCategory).order_by(ServiceCategory.label)))


def list_neighbourhoods(db: Session) -> list[Neighbourhood]:
    return list(db.scalars(select(Neighbourhood).order_by(Neighbourhood.name)))


def list_listings(db: Session) -> list[Mechanic]:
    """Every mechanic with its services, in two queries. The matching engine applies the
    published / suspended / demo filters, so they stay in one tested place. Small table
    (fixture: 10 rows); revisit with a bounding-box query if listings grow."""
    return list(db.scalars(select(Mechanic).options(selectinload(Mechanic.services))))


def get(db: Session, mechanic_id: str) -> Mechanic | None:
    return db.scalar(
        select(Mechanic).where(Mechanic.id == mechanic_id).options(selectinload(Mechanic.services))
    )


def set_availability(
    db: Session, mechanic: Mechanic, status: str, at: datetime, actor_id: int
) -> None:
    """Update the reported status and log the change (US-13, MT-14). Caller commits."""
    db.add(
        MechanicChange(
            mechanic_id=mechanic.id,
            actor_id=actor_id,
            field="availability_status",
            old_value=mechanic.availability_status,
            new_value=status,
            changed_at=at,
        )
    )
    mechanic.availability_status = status
    mechanic.availability_updated_at = at


# --- Admin (#108) -----------------------------------------------------------------------


def list_admin(
    db: Session, status: str | None, offset: int, limit: int, q: str | None = None
) -> tuple[list[Mechanic], int]:
    """Every listing, including suspended, unpublished and demo, optionally by status and by
    a search on the garage name, ID or area (case doesn't matter)."""
    where = [Mechanic.assessment_status == status] if status else []
    if q and q.strip():
        like = f"%{q.strip().lower()}%"
        where.append(
            or_(
                func.lower(Mechanic.name).like(like),
                func.lower(Mechanic.id).like(like),
                func.lower(Mechanic.neighbourhood).like(like),
            )
        )
    total = db.scalar(select(func.count()).select_from(Mechanic).where(*where))
    rows = db.scalars(
        select(Mechanic)
        .where(*where)
        .order_by(Mechanic.id)
        .offset(offset)
        .limit(limit)
        .options(selectinload(Mechanic.services))
    )
    return list(rows), total


def history(db: Session, mechanic_ids: list[str]) -> dict[str, list[MechanicChange]]:
    """Audit log per listing, newest first (MT-14)."""
    out: dict[str, list[MechanicChange]] = {i: [] for i in mechanic_ids}
    rows = db.scalars(
        select(MechanicChange)
        .where(MechanicChange.mechanic_id.in_(mechanic_ids))
        .order_by(MechanicChange.changed_at.desc(), MechanicChange.id.desc())
    )
    for c in rows:
        out[c.mechanic_id].append(c)
    return out


def category_ids(db: Session) -> set[str]:
    return set(db.scalars(select(ServiceCategory.id)))


def log_change(
    db: Session, mechanic_id: str, field: str, old, new, actor_id: int, at: datetime
) -> None:
    """One audit row; values stored as text (dates as ISO). Caller commits."""

    def text(v):
        if v is None or isinstance(v, bool):  # booleans as JSON-style "true"/"false"
            return None if v is None else str(v).lower()
        return v.isoformat() if hasattr(v, "isoformat") else str(v)

    db.add(
        MechanicChange(
            mechanic_id=mechanic_id,
            actor_id=actor_id,
            field=field,
            old_value=text(old),
            new_value=text(new),
            changed_at=at,
        )
    )


def upsert_service(
    db: Session, mechanic: Mechanic, category_id: str
) -> tuple[MechanicService, bool]:
    """The listing's row for a category, and whether it was just created (unverified)."""
    for s in mechanic.services:
        if s.category_id == category_id:
            return s, False
    row = MechanicService(mechanic_id=mechanic.id, category_id=category_id, verification="pending")
    mechanic.services.append(row)
    return row, True
