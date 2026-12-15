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


class AssistantReply(BaseModel):
    reply: str
    sound: SoundResult | None = None
