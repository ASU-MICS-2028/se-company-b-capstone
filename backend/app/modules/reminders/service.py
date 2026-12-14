"""Evaluate owned-vehicle reminders against persisted service and dashboard history."""

from dataclasses import replace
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
CAMRY_SERVICE_RULES = ("R07", "R08")
MINDER_GUIDANCE = "Check the Maintenance Minder for earlier service."
MINDER_OIL_SERVICES = ("engine_oil", engine.OIL_SERVICE)
MINDER_FILTERS = ("engine_air_filter", "cabin_air_filter")
# Only codes with a corresponding verified rule in the current catalogue.
MINDER_SERVICES = {
    "A": ("R09", ("engine_oil",)),
    "0": ("R09", ("engine_oil",)),
    "2": ("R10", MINDER_FILTERS),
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


def _last_oil_meets_spec(vehicle: Vehicle, history: list[ServiceLog]) -> bool | None:
    last_oil = next((row for row in history if row.service_key == engine.OIL_SERVICE), None)
    if last_oil is not None and last_oil.oil_meets_spec is not None:
        return last_oil.oil_meets_spec
    return vehicle.last_oil_meets_spec


def _oil_card(
    vehicle: Vehicle,
    rules: dict[str, RuleApplicability],
    history: list[ServiceLog],
    reading: OdometerReading | None,
    decreases: list[engine.OdometerReading],
    today: date,
) -> ReminderOut:
    oil_history = [row for row in history if row.service_key == engine.OIL_SERVICE]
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
        _last_oil_meets_spec(vehicle, oil_history),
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


def _toyota_interval_card(
    config: RuleApplicability,
    vehicle: Vehicle,
    history: list[engine.ServiceEvent],
    reading: OdometerReading | None,
    decreases: list[engine.OdometerReading],
    today: date,
    *,
    oil_meets_spec: bool | None = None,
) -> ReminderOut:
    rule = config.rule
    condition = vehicle.driving_condition
    service_key = rule.service_type
    explanation = "Check the handbook for the service interval for your driving conditions."
    missing_fields = ("driving_condition",) if condition == "unknown" else ()
    applicable = rule.condition == "base_schedule" or (
        condition != "unknown" and rule.condition == condition
    )
    if rule.condition == "normal_recommended_oil" and condition == "normal":
        applicable = oil_meets_spec is True
        explanation = "The normal schedule requires confirmed use of the specified oil."
        missing_fields = ("last_oil_meets_spec",) if oil_meets_spec is None else ()
    if applicable:
        result = engine.evaluate_interval(
            service_key,
            history,
            _reading(reading) if reading else None,
            today,
            rule_id=config.rule_id,
            interval_months=rule.interval_months,
            interval_km=rule.interval_km,
            confirmed_decreases=decreases,
        )
    else:
        result = engine.Reminder(
            rule_id=config.rule_id,
            missing_fields=missing_fields,
            explanation=explanation,
        )
    return _interval_card(service_key, config, result, reading, today, show_interval=applicable)


def _interval_card(
    service_key: str,
    config: RuleApplicability | None,
    result: engine.Reminder,
    reading: OdometerReading | None,
    today: date,
    *,
    show_interval: bool = True,
    label: str | None = None,
) -> ReminderOut:
    rule = config.rule if config else None
    last = result.last_service
    return ReminderOut(
        rule_id=result.rule_id,
        service_key=service_key,
        label=label or (rule.label if rule else "Engine oil and filter"),
        state=cast(State, result.state),
        state_label=STATE_LABELS[result.state],
        trigger=cast(Trigger, result.trigger),
        due_date=result.due_date,
        due_odometer_km=result.due_odometer_km,
        interval_months=rule.interval_months if rule and show_interval else None,
        interval_km=rule.interval_km if rule and show_interval else None,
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
            service_keys = MINDER_OIL_SERVICES if key == "engine_oil" else (key,)
            last = next((row for row in history if row.service_key in service_keys), None)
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
        explanation=f"{message} {MINDER_GUIDANCE}",
        sources=_sources(config),
        snoozed_until=None,
        search_service=rule.search_service,
        help_link="manual" if state == "unknown" else None,
    )


def _minder_oil_card(
    config: RuleApplicability, history: list[ServiceLog], today: date
) -> ReminderOut:
    service_key = config.rule.service_type
    last = next((row for row in history if row.service_key in MINDER_OIL_SERVICES), None)
    service = replace(_service_event(last), service_key=service_key) if last else None
    if last is None:
        result = engine.Reminder(
            rule_id=config.rule_id,
            missing_fields=("last_service",),
            explanation="Log the last oil service and its Maintenance Minder reset date.",
        )
    elif last.minder_reset_on is None or last.minder_reset_on > today:
        result = engine.Reminder(
            rule_id=config.rule_id,
            last_service=service,
            missing_fields=("minder_reset_on",),
            explanation="Confirm the Maintenance Minder reset date for the last oil service.",
        )
    else:
        result = engine.evaluate_interval(
            service_key,
            [service],
            None,
            today,
            rule_id=config.rule_id,
            interval_months=config.rule.interval_months,
            interval_km=None,
            anchor_date=min(last.service_date, last.minder_reset_on),
        )
    result = replace(result, explanation=f"{result.explanation} {MINDER_GUIDANCE}")
    return _interval_card(service_key, config, result, None, today)


def _minder_filter_card(
    config: RuleApplicability,
    service_key: str,
    exposure_confirmed: bool,
    history: list[engine.ServiceEvent],
    reading: OdometerReading | None,
    decreases: list[engine.OdometerReading],
    today: date,
) -> ReminderOut:
    if exposure_confirmed:
        result = engine.evaluate_interval(
            service_key,
            history,
            _reading(reading) if reading else None,
            today,
            rule_id=config.rule_id,
            interval_months=None,
            interval_km=config.rule.interval_km,
            confirmed_decreases=decreases,
        )
    else:
        result = engine.Reminder(
            rule_id=config.rule_id,
            missing_fields=("regular_dusty_gravel_or_visible_soot",),
            explanation="Confirm whether you regularly drive on dusty gravel or in visible soot.",
        )
    result = replace(result, explanation=f"{result.explanation} {MINDER_GUIDANCE}")
    return _interval_card(
        service_key,
        config,
        result,
        reading,
        today,
        show_interval=exposure_confirmed,
        label=service_key.replace("_", " ").capitalize(),
    )


def _minder_cards(
    db: Session,
    vehicle: Vehicle,
    rules: dict[str, RuleApplicability],
    history: list[ServiceLog],
    reading: OdometerReading | None,
    today: date,
) -> list[ReminderOut]:
    cards = {card.service_key: card for card in _dashboard_cards(db, vehicle, rules, history)}
    if "R09" in rules and "engine_oil" not in cards:
        cards["engine_oil"] = _minder_oil_card(rules["R09"], history, today)
    exposure = vehicle.regular_dusty_gravel_or_visible_soot
    if "R10" in rules and exposure is not False and not all(key in cards for key in MINDER_FILTERS):
        events = [_service_event(row) for row in history]
        decreases = [_reading(row) for row in logs.confirmed_decreases(db, vehicle.id)]
        for key in MINDER_FILTERS:
            if key not in cards:
                cards[key] = _minder_filter_card(
                    rules["R10"], key, exposure is True, events, reading, decreases, today
                )
    if "R11" in rules and "brake_fluid" not in cards:
        cards["brake_fluid"] = _brake_fluid_card(rules["R11"], history, today)
    return list(cards.values())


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
    if vehicle.make == "Toyota" and vehicle.model in ("Corolla", "Camry"):
        decreases = [_reading(row) for row in logs.confirmed_decreases(db, vehicle.id)]
        is_corolla = vehicle.model == "Corolla"
        if is_corolla:
            cards.append(_oil_card(vehicle, rules, history, reading, decreases, today))
        rule_ids = COROLLA_SERVICE_RULES if is_corolla else CAMRY_SERVICE_RULES
        service_events = [_service_event(row) for row in history]
        oil_meets_spec = _last_oil_meets_spec(vehicle, history)
        cards.extend(
            _toyota_interval_card(
                rules[rule_id],
                vehicle,
                service_events,
                reading,
                decreases,
                today,
                oil_meets_spec=oil_meets_spec,
            )
            for rule_id in rule_ids
            if rule_id in rules
        )
    if vehicle.make == "Honda" and rules:
        cards.extend(_minder_cards(db, vehicle, rules, history, reading, today))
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
