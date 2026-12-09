"""Evaluate owned-vehicle reminders against persisted service and dashboard history."""

from datetime import date, datetime
from decimal import Decimal
from typing import cast

from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload, selectinload

from app.core.errors import ApiError
from app.modules.reminders import engine
from app.modules.reminders.models import (
    MinderPrompt,
    ReminderRule,
    ReminderSnooze,
    RuleApplicability,
)
from app.modules.reminders.schemas import (
    LastService,
    ReminderOut,
    SourceOut,
    State,
    Trigger,
    VehicleReminders,
)
from app.modules.service_logs import service as logs
from app.modules.service_logs.models import OdometerReading, ServiceLog
from app.modules.vehicles.models import Vehicle

STATE_LABELS: dict[str, str] = {
    "ok": "Up to date",
    "approaching": "Approaching",
    "overdue": "Overdue",
    "unknown": "Unknown",
}
COROLLA_SERVICE_RULES = ("R03", "R04", "R05")
# Only codes with a corresponding verified rule in the current catalogue.
MINDER_SERVICES = {
    "A": ("R09", ("engine_oil",)),
    "0": ("R09", ("engine_oil",)),
    "2": ("R10", ("engine_air_filter", "cabin_air_filter")),
    "7": ("R11", ("brake_fluid",)),
}


def applicable_rules(db: Session, vehicle: Vehicle) -> list[RuleApplicability]:
    if not vehicle.catalogue_id or not vehicle.handbook_confirmed:
        return []
    return list(
        db.scalars(
            select(RuleApplicability)
            .join(RuleApplicability.rule)
            .where(
                ReminderRule.verified.is_(True),
                ReminderRule.make == vehicle.make,
                ReminderRule.model == vehicle.model,
                RuleApplicability.catalogue_id == vehicle.catalogue_id,
                RuleApplicability.market == vehicle.source_market,
                RuleApplicability.powertrain == vehicle.powertrain,
                RuleApplicability.body_style == vehicle.body_style,
                RuleApplicability.year_from <= vehicle.model_year,
                RuleApplicability.year_to >= vehicle.model_year,
            )
            .options(joinedload(RuleApplicability.rule), selectinload(RuleApplicability.sources))
            .order_by(RuleApplicability.rule_id)
        )
    )


def prompt_history(db: Session, vehicle_id: int) -> list[MinderPrompt]:
    return list(
        db.scalars(
            select(MinderPrompt)
            .where(MinderPrompt.vehicle_id == vehicle_id)
            .order_by(MinderPrompt.reported_at.desc(), MinderPrompt.id.desc())
        )
    )


def report_prompt(db: Session, vehicle: Vehicle, code: str, now: datetime) -> MinderPrompt:
    rules = applicable_rules(db, vehicle)
    if vehicle.make != "Honda" or not rules:
        raise ApiError(400, "not_a_minder_vehicle", "No verified Minder schedule for this vehicle")
    code = code.strip().upper()
    if not code:
        raise ApiError(422, "validation_error", "Enter a dashboard code")
    for prompt in prompt_history(db, vehicle.id):
        if prompt.code == code and prompt.cleared_at is None:
            return prompt
    prompt = MinderPrompt(vehicle_id=vehicle.id, code=code, reported_at=now)
    db.add(prompt)
    db.flush()
    return prompt


def _reading(row: OdometerReading) -> engine.OdometerReading:
    return engine.OdometerReading(row.odometer_km, row.read_at)


def _service_event(row: ServiceLog) -> engine.ServiceEvent:
    return engine.ServiceEvent(
        row.id, row.service_key, row.service_date, row.odometer_km, row.confirmed
    )


def _sources(config: RuleApplicability | None) -> list[SourceOut]:
    if config is None:
        return []
    return [
        SourceOut(source_id=source.source_id, title=source.title, url=source.url)
        for source in sorted(config.sources, key=lambda source: source.source_id)
    ]


def _oil_card(
    vehicle: Vehicle,
    rules: dict[str, RuleApplicability],
    history: list[ServiceLog],
    reading: OdometerReading | None,
    decreases: list[engine.OdometerReading],
    today: date,
) -> ReminderOut:
    oil_history = [row for row in history if row.service_key == engine.OIL_SERVICE]
    last_oil = oil_history[0] if oil_history else None
    oil_meets_spec = vehicle.last_oil_meets_spec
    if last_oil is not None and last_oil.oil_meets_spec is not None:
        oil_meets_spec = last_oil.oil_meets_spec
    snapshot = engine.Vehicle(
        vehicle.catalogue_id,
        vehicle.make,
        vehicle.model,
        vehicle.model_year,
        vehicle.source_market,
        vehicle.powertrain,
        vehicle.body_style,
        vehicle.driving_condition,
        vehicle.handbook_confirmed,
        oil_meets_spec,
    )
    inputs = [
        {
            "verified": True,
            "make": config.rule.make,
            "model": config.rule.model,
            "service_type": config.rule.service_type,
            "condition": config.rule.condition,
            "rule_id": config.rule_id,
            "interval_months": config.rule.interval_months,
            "source_miles": config.rule.source_miles,
            "applicability": [
                {
                    "catalogue_id": config.catalogue_id,
                    "market": config.market,
                    "powertrain": config.powertrain,
                    "body_style": config.body_style,
                    "year_from": config.year_from,
                    "year_to": config.year_to,
                    "source_ids": [source.source_id for source in config.sources],
                }
            ],
        }
        for config in rules.values()
    ]
    result = engine.evaluate_corolla_oil(
        snapshot,
        inputs,
        [_service_event(row) for row in oil_history],
        _reading(reading) if reading else None,
        today,
        confirmed_decreases=decreases,
    )
    return _interval_card(
        engine.OIL_SERVICE, rules.get(result.rule_id or ""), result, reading, today
    )


def _corolla_service_card(
    config: RuleApplicability,
    driving_condition: str,
    history: list[engine.ServiceEvent],
    reading: OdometerReading | None,
    decreases: list[engine.OdometerReading],
    today: date,
) -> ReminderOut:
    rule = config.rule
    condition_matches = driving_condition != "unknown" and rule.condition in (
        "base_schedule",
        driving_condition,
    )
    if not condition_matches:
        result = engine.Reminder(
            rule_id=config.rule_id,
            missing_fields=("driving_condition",) if driving_condition == "unknown" else (),
            explanation="Check the handbook for the service interval for your driving conditions.",
        )
    else:
        result = engine.evaluate_time_and_distance(
            {
                "rule_id": config.rule_id,
                "service_type": rule.service_type,
                "interval_months": rule.interval_months,
                "source_miles": rule.source_miles,
            },
            history,
            _reading(reading) if reading else None,
            today,
            confirmed_decreases=decreases,
        )
    return _interval_card(
        rule.service_type, config, result, reading, today, show_interval=condition_matches
    )


def _interval_card(
    service_key: str,
    config: RuleApplicability | None,
    result: engine.Reminder,
    reading: OdometerReading | None,
    today: date,
    *,
    show_interval: bool = True,
) -> ReminderOut:
    rule = config.rule if config else None
    last = result.last_service
    return ReminderOut(
        rule_id=result.rule_id,
        service_key=service_key,
        label=rule.label if rule else "Engine oil and filter",
        state=cast(State, result.state),
        state_label=STATE_LABELS[result.state],
        trigger=cast(Trigger, result.trigger),
        due_date=result.due_date,
        due_odometer_km=result.due_odometer_km,
        interval_months=rule.interval_months if rule and show_interval else None,
        interval_km=engine.MILES_TO_KM * rule.source_miles
        if rule and show_interval and rule.source_miles
        else None,
        last_service=LastService(service_date=last.service_date, odometer_km=last.odometer_km)
        if last and last.service_date
        else None,
        current_odometer_km=reading.odometer_km if reading else None,
        odometer_stale=reading is not None and (today - reading.read_at.date()).days > 30,
        missing_fields=list(result.missing_fields),
        explanation=result.explanation,
        sources=_sources(config),
        snoozed_until=None,
        search_service=rule.search_service if rule else None,
        help_link="manual" if result.state == "unknown" else None,
    )


def _dashboard_cards(
    db: Session, vehicle: Vehicle, rules: dict[str, RuleApplicability], history: list[ServiceLog]
) -> list[ReminderOut]:
    cards = {}
    for prompt in prompt_history(db, vehicle.id):
        mapping = MINDER_SERVICES.get(prompt.code)
        if prompt.cleared_at is not None or mapping is None:
            continue
        rule_id, services = mapping
        config = rules.get(rule_id)
        if config is None:
            continue
        for key in services:
            if key in cards:
                continue
            last = next((row for row in history if row.service_key == key), None)
            cards[key] = ReminderOut(
                rule_id=rule_id,
                service_key=key,
                label=key.replace("_", " ").capitalize(),
                state="overdue",
                state_label="Overdue",
                trigger="dashboard",
                due_date=prompt.reported_at.date(),
                due_odometer_km=None,
                interval_months=None,
                interval_km=None,
                last_service=LastService(
                    service_date=last.service_date, odometer_km=last.odometer_km
                )
                if last
                else None,
                current_odometer_km=None,
                odometer_stale=False,
                missing_fields=[],
                explanation=f"Due now based on dashboard code {prompt.code}.",
                sources=_sources(config),
                snoozed_until=None,
                search_service=config.rule.search_service,
                help_link=None,
            )
    return list(cards.values())


def _brake_fluid_card(
    config: RuleApplicability, history: list[ServiceLog], today: date
) -> ReminderOut:
    rule = config.rule
    last = next((row for row in history if row.service_key == "brake_fluid"), None)
    due = None
    state: State = "unknown"
    if last is not None and rule.interval_months:
        due = engine.calendar_due(last.service_date, rule.interval_months)
        progress = Decimal((today - last.service_date).days) / (due - last.service_date).days
        if progress >= 1:
            state = "overdue"
        elif progress >= engine.APPROACHING:
            state = "approaching"
        else:
            state = "ok"
    message = (
        f"Brake fluid replacement is due by {due.isoformat()}."
        if due
        else ("Confirm the last brake fluid replacement to calculate its due date.")
    )
    if due == today:
        message = "Brake fluid replacement is due today."
    return ReminderOut(
        rule_id=rule.rule_id,
        service_key="brake_fluid",
        label=rule.label,
        state=state,
        state_label=STATE_LABELS[state],
        trigger="time" if state in ("approaching", "overdue") else "n/a",
        due_date=due,
        due_odometer_km=None,
        interval_months=rule.interval_months,
        interval_km=None,
        last_service=LastService(service_date=last.service_date, odometer_km=last.odometer_km)
        if last
        else None,
        current_odometer_km=None,
        odometer_stale=False,
        missing_fields=[] if last else ["last_service"],
        explanation=f"{message} Check the Maintenance Minder for earlier service.",
        sources=_sources(config),
        snoozed_until=None,
        search_service=rule.search_service,
        help_link="manual" if state == "unknown" else None,
    )


def evaluate(db: Session, vehicle: Vehicle, now: datetime) -> VehicleReminders:
    today = now.date()
    rules = {config.rule_id: config for config in applicable_rules(db, vehicle)}
    history = list(
        db.scalars(
            select(ServiceLog)
            .where(
                ServiceLog.vehicle_id == vehicle.id,
                ServiceLog.confirmed.is_(True),
                ServiceLog.service_date <= today,
            )
            .order_by(ServiceLog.service_date.desc(), ServiceLog.id.desc())
        )
    )
    reading = logs.latest_reading(db, vehicle.id)
    cards = []
    if (vehicle.make, vehicle.model) == ("Toyota", "Corolla"):
        decreases = [_reading(row) for row in logs.confirmed_decreases(db, vehicle.id)]
        cards.append(_oil_card(vehicle, rules, history, reading, decreases, today))
        service_events = [_service_event(row) for row in history]
        cards.extend(
            _corolla_service_card(
                rules[rule_id], vehicle.driving_condition, service_events, reading, decreases, today
            )
            for rule_id in COROLLA_SERVICE_RULES
            if rule_id in rules
        )
    if vehicle.make == "Honda" and rules:
        cards.extend(_dashboard_cards(db, vehicle, rules, history))
        if "R11" in rules and not any(card.rule_id == "R11" for card in cards):
            cards.append(_brake_fluid_card(rules["R11"], history, today))
    supported = any(card.rule_id is not None for card in cards)
    if not cards:
        cards.append(
            ReminderOut(
                rule_id=None,
                service_key="other",
                label="Maintenance schedule",
                state="unknown",
                state_label="Unknown",
                trigger="n/a",
                due_date=None,
                due_odometer_km=None,
                interval_months=None,
                interval_km=None,
                last_service=None,
                current_odometer_km=reading.odometer_km if reading else None,
                odometer_stale=reading is not None and (today - reading.read_at.date()).days > 30,
                missing_fields=[],
                explanation="Check your handbook for the maintenance schedule.",
                sources=[],
                snoozed_until=None,
                search_service=None,
                help_link="manual",
            )
        )

    snoozes = db.scalars(
        select(ReminderSnooze)
        .where(ReminderSnooze.vehicle_id == vehicle.id, ReminderSnooze.snoozed_until > today)
        .order_by(ReminderSnooze.id.desc())
    )
    active = {}
    for snooze in snoozes:
        active.setdefault((snooze.rule_id, snooze.service_key), snooze.snoozed_until)
    for card in cards:
        if card.state != "overdue":
            card.snoozed_until = active.get((card.rule_id, card.service_key))
    return VehicleReminders(
        vehicle_id=vehicle.id,
        evaluated_on=today,
        schedule="supported" if supported else "unknown",
        reminders=cards,
    )


def find_card(result: VehicleReminders, rule_id: str, service_key: str) -> ReminderOut:
    for card in result.reminders:
        if card.rule_id == rule_id and card.service_key == service_key:
            return card
    raise ApiError(404, "not_found", "Reminder not found for this vehicle")
