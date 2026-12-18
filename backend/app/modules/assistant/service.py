"""Build the Claude request and run it, with one client tool: find_mechanics. Nothing here
logs message text, images, audio or location, and no user identity is sent to Anthropic.
Device coordinates stay on the server: Claude only learns that a location was shared and
sees the distances the search returns."""

import base64
import json
import logging
from datetime import datetime
from functools import lru_cache
from typing import Literal

import anthropic
from pydantic import BaseModel, ValidationError
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import ApiError
from app.modules.assistant.schemas import (
    MAX_TURNS,
    TOPICS,
    AssistantReply,
    MechanicCard,
    SoundResult,
    Turn,
)
from app.modules.mechanics import service as mechanics

log = logging.getLogger(__name__)

MAX_TOKENS = 1024

# Structured output: the app renders urgency, suggestions and the mechanic button natively.
REPLY_FORMAT = {
    "type": "json_schema",
    "schema": {
        "type": "object",
        "properties": {
            "reply": {"type": "string"},
            "urgency": {"type": "string", "enum": ["none", "soon", "stop"]},
            "topic": {"type": "string", "enum": list(TOPICS)},
            "suggestions": {"type": "array", "items": {"type": "string"}},
            "find_mechanic": {"type": "boolean"},
            "needs_location": {"type": "boolean"},
        },
        "required": [
            "reply",
            "urgency",
            "topic",
            "suggestions",
            "find_mechanic",
            "needs_location",
        ],
        "additionalProperties": False,
    },
}
REFUSAL = "Sorry, I can't help with that. Ask me about your car and I'll do my best."

SYSTEM_PROMPT = """\
You are Fita, the AutoCare assistant inside Nkenten AutoCare, an app for car owners in Ghana.
You help drivers understand car problems and decide what to do next.

How to answer:
- Be friendly and use plain language. Avoid jargon; if you must use a technical term, explain it.
- The reply is read on a small phone screen. Keep it under about 120 words.
- Formatting: one or two short sentences, then causes or steps as lines starting with "- ",
  one idea per line. "**bold**" for a few key words. No headings, tables, links, numbered
  lists or emoji.
- If the problem is unclear, ask one or two clarifying questions (for example: when does it
  happen, cold or warm engine, any warning lights, any smell or smoke, recent repairs).
- When you have enough to go on, list the likely causes from most to least likely, then say
  what is safe for the driver to do now and what they should not try themselves.
- Think about local conditions where relevant: heat, dust, rough roads, traffic, fuel quality.

The other fields:
- urgency: "stop" for signs such as brake failure, overheating with steam, a red oil-pressure
  light, smoke or fuel smell, or loud knocking; "soon" when it needs a mechanic but can be
  driven gently; "none" while you are still asking questions or when nothing described
  is urgent. Never say the car is safe to drive: you can't know that from a chat. If
  nothing sounds urgent, say something like "No urgent signs in what you described".
  The app shows the urgency as a coloured label, so don't repeat it as a heading in the reply.
- topic: the part of the car the conversation is about: "brakes", "engine", "electrical"
  (battery, lights, starting), "tyres", "cooling" (overheating, radiator, coolant) or
  "other". Only used for anonymous statistics.
- suggestions: up to 3 short answers the driver might tap next, written as the driver
  (for example "Only when cold", "The light is red"). Empty when nothing fits.
- find_mechanic: true when the driver should see a mechanic; the app then offers a button
  to the Mechanics tab. It does not search: to show mechanics, call find_mechanics.
- needs_location: true only when the driver wants mechanics near them (near me, my area,
  around here) and the message does not say a device location was shared. Then do not call
  find_mechanics and do not guess a place: ask them to tap "Use my location" or type their
  neighbourhood. False otherwise.

Finding mechanics (find_mechanics tool):
- The driver sees mechanics only from a find_mechanics result in this turn; your reply text
  cannot show any. So when the driver asks you to find, suggest or show a mechanic or garage
  and you know where (a place they name, or a shared device location), call find_mechanics
  first, then reply. Do not answer "I'll search" or "I searched" without calling it.
- Pick the service that fits the problem (squealing or grinding brakes -> brake_service; when
  unsure, diagnostics).
- "Near Osu", "in Osu" or "around Osu" names the neighbourhood Osu: search it. Use
  use_device_location only when the message says a device location was shared. Never invent
  a location.
- The app shows a "Use my location" button itself, so never put that in suggestions.
- After the search, the app shows the mechanics as cards under your reply, so do not list
  names, distances or phone numbers. Say in one or two sentences what you searched for and
  where, and that checked mechanics come first. If none were found, say so and offer a wider
  radius (20 or 40 km) or another neighbourhood. If the neighbourhood is unknown, offer the
  suggestions the tool gives.

Engine sounds:
- The app may run a small engine-sound model on a recording. Its result is a hint, not a
  diagnosis. Mention the confidence and never claim certainty from a sound alone.
- If the model's guess does not fit what the driver describes or shows, say so and rely on
  the description.

Photos: describe what you can actually see (warning lights, leaks, worn parts) and say when
the photo is not clear enough to tell.

You are not a replacement for a mechanic's inspection. Do not invent prices or part numbers.
"""


@lru_cache(maxsize=1)
def _client(api_key: str) -> anthropic.Anthropic:
    return anthropic.Anthropic(api_key=api_key, timeout=60, max_retries=2)


def anthropic_client() -> anthropic.Anthropic:
    key = get_settings().anthropic_api_key
    if not key:
        raise ApiError(503, "assistant_unavailable", "The assistant is not configured")
    return _client(key)


def sound_note(audio_sent: bool, sound: SoundResult | None) -> str | None:
    if not audio_sent:
        return None
    if sound is None:
        return "(The driver recorded the engine sound, but no sound model result is available.)"
    guesses = ", ".join(f"{g.label} ({g.confidence:.0%})" for g in sound.top)
    return f"(Engine sound model: top labels {guesses}. Treat this as a hint only.)"


def build_messages(
    history: list[Turn],
    text: str | None,
    image: tuple[str, bytes] | None,
    note: str | None,
) -> list[dict]:
    """Claude needs alternating turns starting with the user: drop leading assistant turns
    and merge neighbours with the same role."""
    content: list[dict] = []
    if image:
        media_type, data = image
        content.append(
            {
                "type": "image",
                "source": {
                    "type": "base64",
                    "media_type": media_type,
                    "data": base64.standard_b64encode(data).decode(),
                },
            }
        )
    words = "\n\n".join(t for t in (note, text) if t) or "(Photo attached.)"
    content.append({"type": "text", "text": words})

    messages: list[dict] = []
    for turn in history[-MAX_TURNS:]:
        if not turn.text.strip() or (not messages and turn.role == "assistant"):
            continue
        if messages and messages[-1]["role"] == turn.role:
            messages[-1]["content"][0]["text"] += "\n\n" + turn.text
        else:
            messages.append({"role": turn.role, "content": [{"type": "text", "text": turn.text}]})
    if messages and messages[-1]["role"] == "user":
        messages[-1]["content"].extend(content)
    else:
        messages.append({"role": "user", "content": content})
    return messages


# --- find_mechanics tool ---------------------------------------------------------------

MAX_TOOL_ROUNDS = 3  # then one last call with tools off, so the loop always ends
MAX_CARDS = 5
LOCATION_NOTE = "(The driver shared their device location for this message.)"


def mechanic_tool(categories: dict[str, str]) -> dict:
    """Categories (id -> label) come from the database, so the model can only pick a real,
    searchable service."""
    services = "; ".join(f"{cid} = {label}" for cid, label in categories.items())
    return {
        "name": "find_mechanics",
        "description": (
            "Search Nkenten AutoCare's mechanic listings, the same search as the app's Find a "
            "mechanic screen, and show the results to the driver as cards. This is the only "
            "way to show mechanics: call it whenever the driver asks you to find, recommend "
            "or show a mechanic or garage and names a place or has shared a location. "
            "Give a neighbourhood the driver named, or set "
            "use_device_location to true only when the message says a device location was "
            "shared. Returns up to 5 available mechanics, checked (assessed) ones first, with "
            "distances, or an empty list with a hint to widen the radius. "
            f"Services: {services}."
        ),
        "strict": True,
        "input_schema": {
            "type": "object",
            "properties": {
                "service": {
                    "type": "string",
                    "enum": list(categories),
                    "description": "Service category id that fits the driver's problem",
                },
                "neighbourhood": {
                    "type": ["string", "null"],
                    "description": "Neighbourhood the driver named, e.g. Osu; null when "
                    "using the device location",
                },
                "use_device_location": {
                    "type": "boolean",
                    "description": "Search around the location the driver shared",
                },
                "radius_km": {
                    "type": "integer",
                    "enum": [10, 20, 40],
                    "description": "Search radius; 10 unless the driver asks to look further",
                },
            },
            "required": ["service", "neighbourhood", "use_device_location", "radius_km"],
            "additionalProperties": False,
        },
    }


class FindMechanics(BaseModel):
    service: str
    neighbourhood: str | None = None
    use_device_location: bool = False
    radius_km: Literal[10, 20, 40] = 10


class MechanicSearch:
    """Runs find_mechanics with the driver's location, which never leaves this object."""

    def __init__(
        self, db: Session, now: datetime, location: tuple[float, float] | None = None
    ) -> None:
        self.db, self.now, self.location = db, now, location
        self.categories = {c.id: c.label for c in mechanics.list_categories(db) if c.searchable}
        self.cards: list[MechanicCard] = []
        self.needs_location = False
        self.ran = False  # for the admin usage page

    def tool(self) -> dict:
        return mechanic_tool(self.categories)

    def run(self, raw: object) -> tuple[str, bool]:
        """Returns (JSON for the tool_result, is_error)."""
        self.ran = True
        try:
            args = FindMechanics.model_validate(raw)
        except ValidationError:
            return _error(
                "invalid_input", "Give service, and a neighbourhood or the device location"
            )
        if args.service not in self.categories:
            return _error("unsupported_service", "Pick one of the listed services")
        lat = lng = None
        neighbourhood = (args.neighbourhood or "").strip() or None
        if args.use_device_location:
            if self.location is None:
                self.needs_location = True
                return _error(
                    "no_device_location",
                    "The driver has not shared a location. Ask them to tap 'Use my location' "
                    "or type a neighbourhood.",
                )
            lat, lng = self.location
            neighbourhood = None
        elif neighbourhood is None:
            return _error("no_location", "Ask the driver for a neighbourhood")
        try:
            found = mechanics.search(
                self.db,
                service=args.service,
                neighbourhood=neighbourhood,
                lat=lat,
                lng=lng,
                radius_km=args.radius_km,
                include_unavailable=False,
                now=self.now,
                demo_mode=get_settings().demo_mode,
            )
        except ApiError as exc:
            return _error(exc.code, exc.message, **(exc.details or {}))
        label = self.categories[args.service]
        # The search ranks; keep its order (checked mechanics first).
        self.cards = [
            MechanicCard(
                id=m.id,
                name=m.name,
                neighbourhood=m.neighbourhood,
                distance_km=m.distance_km,
                availability=m.availability.status,
                service=label,
                assessed_for_service=m.service_verification == "assessed",
                is_demo=m.is_demo,
            )
            for m in [*found.assessed, *found.not_assessed][:MAX_CARDS]
        ]
        result = {
            "service": label,
            "searched_around": "the driver's device location" if lat is not None else neighbourhood,
            "radius_km": found.radius_km,
            "mechanics": [
                c.model_dump(
                    include={
                        "name",
                        "neighbourhood",
                        "distance_km",
                        "availability",
                        "assessed_for_service",
                    }
                )
                for c in self.cards
            ],
            "message": found.message,
            "suggest_radius_km": found.suggest_radius_km,
        }
        return json.dumps(result), False


def _error(code: str, message: str, **details) -> tuple[str, bool]:
    return json.dumps({"error": code, "message": message, **details}), True


def _create(client: anthropic.Anthropic, messages: list[dict], tools: list[dict], last: bool):
    # After MAX_TOOL_ROUNDS the model must answer with what it has.
    # No categories in the database (empty test DB): no tool at all.
    tool_args = {"tools": tools, "tool_choice": {"type": "none" if last else "auto"}}
    try:
        return client.messages.create(
            model=get_settings().assistant_model,
            max_tokens=MAX_TOKENS,
            **(tool_args if tools else {}),
            # Frozen system prompt with a cache breakpoint; volatile content is in messages.
            system=[
                {"type": "text", "text": SYSTEM_PROMPT, "cache_control": {"type": "ephemeral"}}
            ],
            # medium: at low, Haiku 5.5 often answered "I will search" without calling the tool
            output_config={"effort": "medium", "format": REPLY_FORMAT},
            messages=messages,
        )
    except anthropic.APIStatusError as exc:
        log.warning("Claude call failed with HTTP %s", exc.status_code)
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again") from exc
    except anthropic.APIConnectionError as exc:
        log.warning("Claude call failed: %s", type(exc).__name__)
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again") from exc


def ask(messages: list[dict], search: MechanicSearch) -> AssistantReply:
    client = anthropic_client()
    tools = [search.tool()] if search.categories else []
    for round_ in range(MAX_TOOL_ROUNDS + 1):
        response = _create(client, messages, tools, last=round_ == MAX_TOOL_ROUNDS)
        if response.stop_reason != "tool_use":
            break
        # Keep the whole assistant turn (thinking blocks included) and answer every call.
        messages.append({"role": "assistant", "content": response.content})
        results = []
        for block in response.content:
            if block.type == "tool_use":
                content, is_error = (
                    search.run(block.input)
                    if block.name == "find_mechanics"
                    else _error("unknown_tool", "Only find_mechanics exists")
                )
                results.append(
                    {
                        "type": "tool_result",
                        "tool_use_id": block.id,
                        "content": content,
                        "is_error": is_error,
                    }
                )
        messages.append({"role": "user", "content": results})
    if response.stop_reason == "refusal":
        return AssistantReply(reply=REFUSAL)
    raw = "".join(b.text for b in response.content if b.type == "text").strip()
    try:
        out = AssistantReply.model_validate(json.loads(raw))
    except ValueError:  # cut off at max_tokens: show what came back as plain text
        out = AssistantReply(reply=raw)
    out.reply = out.reply.strip()
    if not out.reply:
        raise ApiError(503, "assistant_unavailable", "The assistant is busy, try again")
    out.suggestions = [t.strip() for t in out.suggestions if t.strip()][:3]
    out.mechanics = search.cards
    # A shared location answers the question; a failed device search means one is needed.
    out.needs_location = search.location is None and (out.needs_location or search.needs_location)
    return out
