"""USSD screens for finding a checked mechanic (US-22, ADR-007 section 5).

Stateless: the shared gateway sends ``path``, everything typed since the caller chose
AutoCare, and each screen is rebuilt from it. Pure, apart from the ``find`` callback the
router passes in to run the existing mechanic search. No SMS is sent: that part of US-22
comes after the demo. Every screen stays under 160 characters (``MAX_CHARS``).
"""

from collections.abc import Callable, Sequence
from dataclasses import dataclass

MAX_CHARS = 160
AREAS_PER_PAGE = 8
MORE = "0"
SHOWN = 3  # mechanics listed per search
NAME_CHARS = 26

# Searchable categories in menu order, with labels short enough for a phone screen.
SERVICES: tuple[tuple[str, str], ...] = (
    ("brake_service", "Brakes"),
    ("tyre_service", "Tyres"),
    ("battery_electrical", "Battery"),
    ("oil_service", "Oil service"),
    ("cooling_system", "Overheating"),
    ("diagnostics", "Engine check"),
    ("suspension_steering", "Suspension"),
    ("transmission", "Gearbox"),
    ("air_conditioning", "Air con"),
)

AVAILABILITY = {
    "available": "Available",
    "busy": "Busy",
    "unavailable": "Unavailable",
    "unknown": "Availability unknown",
}


@dataclass(frozen=True)
class Found:
    """One mechanic from the search, reduced to what a USSD screen can show."""

    name: str
    neighbourhood: str
    distance_km: float
    availability: str
    reported_ago: str | None
    assessed_on: str | None
    is_demo: bool


Finder = Callable[[str, str], tuple[int, list[Found], str | None]]


def screen(path: Sequence[str], areas: Sequence[str], find: Finder) -> tuple[str, bool]:
    """(message, end) for this point in the session."""
    if not path:
        lines = [f"{i}. {label}" for i, (_, label) in enumerate(SERVICES, 1)]
        return "AutoCare: what do you need?\n" + "\n".join(lines), False

    service = _pick(path[0], len(SERVICES))
    if service is None:
        return "Invalid choice. Dial again to start over.", True
    service_id, _ = SERVICES[service]

    # Area pages: each "0" moves to the next page; the first other key picks an area.
    page, rest = 0, list(path[1:])
    while rest and rest[0] == MORE and (page + 1) * AREAS_PER_PAGE < len(areas):
        page += 1
        rest.pop(0)
    on_page = list(areas[page * AREAS_PER_PAGE : (page + 1) * AREAS_PER_PAGE])
    if not rest:
        lines = [f"{i}. {name}" for i, name in enumerate(on_page, 1)]
        if (page + 1) * AREAS_PER_PAGE < len(areas):
            lines.append(f"{MORE}. More")
        return "Your area?\n" + "\n".join(lines), False

    area = _pick(rest[0], len(on_page))
    if area is None:
        return "Invalid choice. Dial again to start over.", True
    area_name = on_page[area]

    radius, found, message = find(service_id, area_name)
    found = found[:SHOWN]
    if not found:
        message = message or "No assessed mechanics here yet"
        hint = " Try a nearby area."
        return (message + hint if len(message + hint) <= MAX_CHARS else message), True

    if len(rest) == 1:
        lines = [f"{i}. {_line(m)}" for i, m in enumerate(found, 1)]
        return f"Checked, {radius} km of {area_name}:\n" + "\n".join(lines), False

    pick = _pick(rest[1], len(found))
    if pick is None:
        return "Invalid choice. Dial again to start over.", True
    return _detail(found[pick]), True


def _pick(key: str, count: int) -> int | None:
    """'2' -> index 1, if it is one of the numbered options."""
    return int(key) - 1 if key.isdigit() and 1 <= int(key) <= count else None


def _short(name: str) -> str:
    name = name.replace("DEMO - ", "DEMO ")  # D-007: the DEMO label always stays
    return name if len(name) <= NAME_CHARS else name[: NAME_CHARS - 1] + "…"


def _line(m: Found) -> str:
    # Only flag what should put a caller off; "unknown" is spelled out on the detail screen.
    flag = f" ({m.availability})" if m.availability in ("busy", "unavailable") else ""
    return f"{_short(m.name)} {m.distance_km:g}km{flag}"


def _detail(m: Found) -> str:
    availability = AVAILABILITY.get(m.availability, AVAILABILITY["unknown"])
    if m.reported_ago:
        label = "last report" if m.availability == "unknown" else "reported"
        availability = f"{availability}, {label} {m.reported_ago}"
    lines = [_short(m.name), f"{m.neighbourhood}, {m.distance_km:g} km", availability]
    if m.assessed_on:
        lines.append(f"Checked by Nkenten {m.assessed_on}")
    lines.append(
        "Demo garage: no call or SMS is sent." if m.is_demo else "Number in the AutoCare app."
    )
    return "\n".join(lines)
