from datetime import date, datetime
from typing import Literal

from pydantic import BaseModel, Field, field_validator, model_validator

Verification = Literal["assessed", "self_reported", "pending"]
Availability = Literal["available", "busy", "unavailable", "unknown"]
AssessmentStatus = Literal["assessed", "pending", "self_reported", "suspended"]


class ServiceCategoryOut(BaseModel):
    id: str = Field(examples=["brake_service"])
    label: str
    searchable: bool


class NeighbourhoodOut(BaseModel):
    name: str = Field(examples=["Osu"])


class MechanicServiceOut(BaseModel):
    category: str
    label: str
    verification: Verification
    assessed_on: date | None
    assessor: str | None = Field(description="Who assessed this service; null unless assessed")
    basis: str | None = Field(
        None, description="What this service's assessment was based on; null unless assessed"
    )


class AvailabilityOut(BaseModel):
    status: Availability = Field(description="Effective: reports older than 24 h become unknown")
    reported_status: Literal["available", "busy", "unavailable"] | None
    reported_at: datetime | None = Field(description="Show as 'updated X hours ago' (US-11)")


class SearchResult(BaseModel):
    id: str = Field(examples=["M01"])
    name: str
    neighbourhood: str
    distance_km: float = Field(description="Straight-line, rounded half-up to 0.1")
    availability: AvailabilityOut
    assessment_status: AssessmentStatus
    service_verification: Verification = Field(description="For the requested service")
    assessed_on: date | None
    is_demo: bool


class SearchResponse(BaseModel):
    """Matching spec, 'Request and result'."""

    service: str
    radius_km: Literal[10, 20, 40]
    origin_precision: Literal["neighbourhood", "device"]
    assessed: list[SearchResult]
    not_assessed: list[SearchResult] = Field(description="Collapsed section in the UI")
    suggest_radius_km: Literal[20, 40] | None = Field(description="Set when assessed is empty")
    hidden_unavailable: int = Field(
        0,
        description="All matching mechanics hidden because they reported unavailable",
    )
    hidden_assessed: int = Field(
        description="Checked mechanics hidden because they reported unavailable"
    )
    message: str | None = Field(examples=["No assessed mechanics here yet"])


class ContactOut(BaseModel):
    mode: Literal["demo_dialog", "phone"]
    display_name: str
    phone: str | None = Field(description="Never set for demo records")


class MechanicProfile(BaseModel):
    """US-11. Assessed and self-reported services are listed separately."""

    id: str
    name: str
    neighbourhood: str
    service_radius_km: float
    assessment_status: AssessmentStatus
    assessed_on: date | None
    assessor: str | None
    assessment_basis: str | None
    assessed_services: list[MechanicServiceOut]
    other_services: list[MechanicServiceOut] = Field(description="Self-reported or pending")
    availability: AvailabilityOut
    contact: ContactOut
    is_demo: bool


# ---- admin ----


def _blank_to_none(v):
    """Blank text counts as missing. Runs before assignment, so it doesn't mark a field as
    sent (model_fields_set drives "omitted keeps its value" in the admin update)."""
    return v.strip() or None if isinstance(v, str) else v


class ServiceAssessmentIn(BaseModel):
    """US-12: assessor and assessed_on required when verification is `assessed` (else 422)."""

    category: str
    verification: Verification
    assessor: str | None = Field(None, max_length=120)
    assessed_on: date | None = None
    basis: str | None = Field(
        None,
        max_length=500,
        description="Optional. Left out keeps the current basis; null clears it",
        examples=["Practical check: diagnosed and fixed a charging fault on a test car"],
    )

    _blank = field_validator("assessor", "basis", mode="before")(_blank_to_none)

    @model_validator(mode="after")
    def _assessed_needs_who_and_when(self):
        if self.verification == "assessed" and not (self.assessor and self.assessed_on):
            raise ValueError(
                f"{self.category}: assessor and assessed_on are required when assessed"
            )
        return self


class AssessmentIn(BaseModel):
    """US-12, US-14. Replaces the overall assessment. `services` lists only the categories to
    add or change; services not listed are left as they are."""

    assessment_status: AssessmentStatus
    assessed_on: date | None = None
    assessor: str | None = Field(None, max_length=120)
    assessment_basis: str | None = Field(None, max_length=500)
    suspension_reason: str | None = Field(
        None, max_length=300, description="Required when suspended"
    )
    services: list[ServiceAssessmentIn] | None = None

    _blank = field_validator("assessor", "assessment_basis", "suspension_reason", mode="before")(
        _blank_to_none
    )

    @model_validator(mode="after")
    def _status_rules(self):
        if self.assessment_status == "assessed" and not (self.assessor and self.assessed_on):
            raise ValueError("assessor and assessed_on are required when assessed")
        if self.assessment_status == "suspended" and not self.suspension_reason:
            raise ValueError("suspension_reason is required when suspended")
        categories = [s.category for s in self.services or []]
        if len(categories) != len(set(categories)):
            raise ValueError("each service category may appear only once")
        return self


class AvailabilityIn(BaseModel):
    """US-13. Admin or the mechanic themself. Timestamp is set by the server."""

    status: Literal["available", "busy", "unavailable"]


class ComplaintIn(BaseModel):
    description: str = Field(min_length=1, max_length=2000)


class ComplaintPatch(BaseModel):
    mechanic_response: str | None = Field(None, max_length=2000)
    status: Literal["open", "dismissed", "upheld"] | None = None


class ComplaintOut(BaseModel):
    id: int
    mechanic_id: str
    description: str
    mechanic_response: str | None
    status: Literal["open", "dismissed", "upheld"]
    created_at: datetime
    resolved_at: datetime | None


class MechanicChangeOut(BaseModel):
    field: str
    old_value: str | None
    new_value: str | None
    actor_id: int | None
    actor_deleted: bool | None = None
    changed_at: datetime


class AdminMechanicOut(MechanicProfile):
    published: bool
    suspension_reason: str | None
    owner_name: str | None = None  # set on listings added by an admin (#162)
    owner_phone: str | None = None
    references: str | None = None
    history: list[MechanicChangeOut]


class MyServiceOut(BaseModel):
    category: str
    label: str
    verification: Verification


class MyListingOut(BaseModel):
    """M1-M3 (#194): the signed-in mechanic's own listing. `paused_reason` is only ever sent
    to this mechanic and to admins, never on a driver route (Figma H4)."""

    id: str
    name: str
    neighbourhood: str
    service_radius_km: float
    services: list[MyServiceOut]
    availability: AvailabilityOut
    published: bool = Field(description="False until Nkenten assesses a first service (H6)")
    paused: bool = Field(description="True while the listing is suspended (US-27, M3)")
    paused_reason: str | None
    is_demo: bool
