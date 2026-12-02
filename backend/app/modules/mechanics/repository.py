"""Data access for mechanic search, profiles and availability (#107). Services never build
queries (ADR-005, Repository)."""

from datetime import datetime

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

from app.modules.mechanics.models import Mechanic, MechanicChange, Neighbourhood, ServiceCategory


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
