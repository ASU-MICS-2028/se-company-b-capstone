from datetime import date, datetime
from typing import Literal

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field

from app.core.types import Km, OdometerKm

ServiceKey = Literal[
    "engine_oil_and_filter",
    "engine_oil",
    "tyre_rotation",
    "brake_inspection",
    "cabin_air_filter",
    "engine_air_filter",
    "brake_fluid",
    "other",
]


class OdometerIn(BaseModel):
    odometer_km: OdometerKm = Field(description="Whole km, 0 to 1,000,000")
    read_at: AwareDatetime | None = Field(None, description="Defaults to now. Future rejected.")


class OdometerOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    odometer_km: Km
    read_at: datetime
    source: Literal["manual", "obd"]


class ServiceLogIn(BaseModel):
    """US-04. A combined engine+cabin filter job is sent as two service_keys."""

    service_keys: list[ServiceKey] = Field(min_length=1, examples=[["engine_oil_and_filter"]])
    service_date: date = Field(description="Future dates rejected (400 `future_date`)")
    odometer_km: OdometerKm | None = Field(None, description="Whole km, 0 to 1,000,000")
    oil_meets_spec: bool | None = None
    minder_reset_on: date | None = Field(None, description="Honda Minder reset (R09)")
    notes: str | None = Field(None, max_length=500)


class ServiceLogOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    service_key: ServiceKey
    service_date: date
    odometer_km: Km | None
    confirmed: bool
    oil_meets_spec: bool | None
    minder_reset_on: date | None
    notes: str | None
    created_at: datetime
