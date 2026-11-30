from decimal import Decimal
from typing import Annotated

from pydantic import Field, PlainSerializer

# Exact decimal internally (thresholds like 16093.44 km), JSON number on the wire.
Km = Annotated[Decimal, PlainSerializer(float, return_type=float, when_used="json")]

# Odometer *input* (Elise, #68): whole kilometres, 0 to 1,000,000. Outputs stay Km.
MAX_ODOMETER_KM = 1_000_000
OdometerKm = Annotated[int, Field(ge=0, le=MAX_ODOMETER_KM, examples=[48000])]
# A rise faster than this since the latest reading needs `confirm_jump` (proposed; G&I to confirm).
MAX_PLAUSIBLE_KM_PER_DAY = 1_000
