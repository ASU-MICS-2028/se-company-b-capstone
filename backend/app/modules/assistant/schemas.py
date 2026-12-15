from typing import Literal

from pydantic import BaseModel, Field

MAX_TURNS = 20


class Turn(BaseModel):
    role: Literal["user", "assistant"]
    text: str


class SoundGuess(BaseModel):
    label: str
    confidence: float = Field(ge=0, le=1)


class SoundResult(SoundGuess):
    top: list[SoundGuess]  # up to 3, best first


Urgency = Literal["none", "safe", "soon", "stop"]


class AssistantReply(BaseModel):
    reply: str = Field(description="Plain text; `**bold**` and lines starting `- ` only")
    urgency: Urgency = Field(
        "none",
        description="none (no verdict yet), safe (safe to drive), soon (drive gently to a "
        "mechanic soon) or stop (stop driving now)",
    )
    suggestions: list[str] = Field([], description="Up to 3 short replies the driver can tap")
    find_mechanic: bool = Field(False, description="Show a button to the Mechanics tab")
    sound: SoundResult | None = None
