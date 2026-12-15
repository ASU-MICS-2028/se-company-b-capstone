"""Reminder cards and driver-reported Maintenance Minder prompts."""

from datetime import timedelta

from fastapi import APIRouter, status
from sqlalchemy import delete, select

from app.core.clock import Now
from app.core.db import DbSession
from app.core.errors import ERRORS, ApiError
from app.modules.auth.deps import CurrentUser
from app.modules.reminders import service
from app.modules.reminders.models import MinderPrompt, ReminderSnooze
from app.modules.reminders.schemas import (
    CompleteIn,
    MinderPromptIn,
    MinderPromptOut,
    ReminderOut,
    SnoozeIn,
    VehicleReminders,
)
from app.modules.service_logs import service as logs
from app.modules.service_logs.schemas import ServiceLogIn
from app.modules.vehicles import service as vehicles

router = APIRouter(prefix="/vehicles/{vehicle_id}/reminders", tags=["reminders"], responses=ERRORS)
prompts = APIRouter(
    prefix="/vehicles/{vehicle_id}/minder-prompts", tags=["reminders"], responses=ERRORS
)


@router.get("")
def list_reminders(vehicle_id: int, user: CurrentUser, db: DbSession, now: Now) -> VehicleReminders:
    return service.evaluate(db, vehicles.get(db, user.id, vehicle_id), now)


@router.post("/{rule_id}/snooze")
def snooze_reminder(
    vehicle_id: int, rule_id: str, body: SnoozeIn, user: CurrentUser, db: DbSession, now: Now
) -> ReminderOut:
    logs.begin_write(db)
    vehicle = vehicles.get(db, user.id, vehicle_id)
    card = service.find_card(service.evaluate(db, vehicle, now), rule_id, body.service_key)
    if card.state == "overdue":
        raise ApiError(409, "cannot_snooze_overdue", "An overdue reminder cannot be snoozed")
    today = now.date()
    if body.until <= today:
        raise ApiError(422, "validation_error", "Choose a future snooze date")
    if body.until > today + timedelta(days=30):
        raise ApiError(422, "snooze_too_long", "Snooze is limited to 30 days")
    db.add(
        ReminderSnooze(
            vehicle_id=vehicle_id,
            rule_id=rule_id,
            service_key=card.service_key,
            snoozed_until=body.until,
        )
    )
    db.commit()
    return card.model_copy(update={"snoozed_until": body.until})


@router.post("/{rule_id}/complete", status_code=status.HTTP_201_CREATED)
def complete_reminder(
    vehicle_id: int, rule_id: str, body: CompleteIn, user: CurrentUser, db: DbSession, now: Now
) -> ReminderOut:
    logs.begin_write(db)
    vehicle = vehicles.get(db, user.id, vehicle_id)
    service.find_card(service.evaluate(db, vehicle, now), rule_id, body.service_key)
    entry = ServiceLogIn.model_validate(
        {**body.model_dump(exclude={"service_key"}), "service_keys": [body.service_key]}
    )
    logs.log_service(db, vehicle_id, entry, now=now, commit=False)
    db.execute(
        delete(ReminderSnooze).where(
            ReminderSnooze.vehicle_id == vehicle_id,
            ReminderSnooze.rule_id == rule_id,
            ReminderSnooze.service_key == body.service_key,
        )
    )
    refreshed = service.evaluate(db, vehicle, now)
    card = next(card for card in refreshed.reminders if card.service_key == body.service_key)
    db.commit()
    return card


@prompts.get("")
def list_minder_prompts(vehicle_id: int, user: CurrentUser, db: DbSession) -> list[MinderPromptOut]:
    vehicles.get(db, user.id, vehicle_id)
    return [
        MinderPromptOut.model_validate(prompt, from_attributes=True)
        for prompt in service.prompt_history(db, vehicle_id)
    ]


@prompts.post("", status_code=status.HTTP_201_CREATED)
def report_minder_prompt(
    vehicle_id: int, body: MinderPromptIn, user: CurrentUser, db: DbSession, now: Now
) -> MinderPromptOut:
    logs.begin_write(db)
    vehicle = vehicles.get(db, user.id, vehicle_id)
    prompt = service.report_prompt(db, vehicle, body.code, now)
    result = MinderPromptOut.model_validate(prompt, from_attributes=True)
    db.commit()
    return result


@prompts.post("/{prompt_id}/clear")
def clear_minder_prompt(
    vehicle_id: int, prompt_id: int, user: CurrentUser, db: DbSession, now: Now
) -> MinderPromptOut:
    logs.begin_write(db)
    vehicles.get(db, user.id, vehicle_id)
    prompt = db.scalar(
        select(MinderPrompt).where(
            MinderPrompt.id == prompt_id, MinderPrompt.vehicle_id == vehicle_id
        )
    )
    if prompt is None:
        raise ApiError(404, "not_found", "Maintenance Minder prompt not found")
    if prompt.cleared_at is None:
        prompt.cleared_at = now
    result = MinderPromptOut.model_validate(prompt, from_attributes=True)
    db.commit()
    return result
