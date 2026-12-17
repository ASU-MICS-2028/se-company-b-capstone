from datetime import date
from typing import Literal

from pydantic import BaseModel, Field

from app.modules.mechanics.schemas import Availability

MAX_TURNS = 20


class Turn(BaseModel):
    role: Literal["user", "assistant"]
    text: str


class SoundGuess(BaseModel):
    label: str
    confidence: float = Field(ge=0, le=1)


class SoundResult(SoundGuess):
    top: list[SoundGuess]  # up to 3, best first


# No "safe": a chat can't know a car is safe to drive (R-12, review of #236).
Urgency = Literal["none", "soon", "stop"]
# Coarse problem area, for the admin usage page only (never shown to the driver).
TOPICS = ("brakes", "engine", "electrical", "tyres", "cooling", "other")
Topic = Literal["brakes", "engine", "electrical", "tyres", "cooling", "other"]


class MechanicCard(BaseModel):
    """A mechanic the assistant found, built from the search result (never from model text)."""

    id: str = Field(examples=["M01"])
    name: str
    neighbourhood: str
    distance_km: float
    availability: Availability = Field(description="Effective status (24 h freshness)")
    service: str = Field(description="Label of the service searched for")
    assessed_for_service: bool = Field(description="Checked for that service")
    is_demo: bool


class AssistantReply(BaseModel):
    reply: str = Field(description="Plain text; `**bold**` and lines starting `- ` only")
    urgency: Urgency = Field(
        "none",
        description="none (still asking, or no urgent signs), soon (drive gently to a "
        "mechanic soon) or stop (stop driving now)",
    )
    suggestions: list[str] = Field([], description="Up to 3 short replies the driver can tap")
    find_mechanic: bool = Field(False, description="Show a button to the Mechanics tab")
    needs_location: bool = Field(
        False,
        description="The driver asked for mechanics near them but shared no location: offer "
        "'Use my location', then resend the question with lat/lng",
    )
    mechanics: list[MechanicCard] = Field(
        [], description="Up to 5 mechanics from the search, checked ones first"
    )
    sound: SoundResult | None = None
    topic: Topic = Field("other", exclude=True)


# --- Admin usage (GET /admin/assistant/usage) --------------------------------------------


class UsageDay(BaseModel):
    date: date
    messages: int = Field(description="Answered messages")
    errors: int = Field(description="Claude did not answer (503)")
    limited: int = Field(description="Refused by the daily cap (429)")


class UsageTotals(BaseModel):
    messages: int
    errors: int
    limited: int
    searched_mechanics: int = Field(description="Answers where find_mechanics ran")
    needs_location: int
    avg_latency_ms: int | None = Field(description="Mean time to answer; null with no answers")


class AssistantUsage(BaseModel):
    days: int
    since: date = Field(description="First day counted (UTC), today included in the range")
    totals: UsageTotals
    by_day: list[UsageDay] = Field(description="Every day in the range, oldest first")
    by_input: dict[str, int] = Field(description="text, photo, sound; a message can have several")
    by_topic: dict[str, int]
    by_urgency: dict[str, int]
