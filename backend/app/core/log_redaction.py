"""Keep exact driver coordinates out of the server logs (MT-15, US-09).

The app never logs or stores search coordinates, but uvicorn's access log prints the full
request line, query string included: ``GET /api/v1/mechanics/search?lat=5.55&lng=-0.18``.
``install()`` adds a filter that replaces ``lat`` and ``lng`` values with ``***`` before the
line is written. Push tokens in ``DELETE /api/v1/me/devices/<token>`` become ``***`` too.
Call it once at startup.
"""

import logging
import re

REDACTED_PARAMS = ("lat", "lng")
_PATTERN = re.compile(r"(?<=[?&])(" + "|".join(REDACTED_PARAMS) + r")=[^&\s\"]*")
_DEVICE = re.compile(r"(?<=/me/devices/)[^?\s\"]+")


def redact(text: str) -> str:
    """``/search?service=x&lat=5.5&lng=-0.1`` -> ``/search?service=x&lat=***&lng=***``"""
    return _DEVICE.sub("***", _PATTERN.sub(r"\1=***", text))


class RedactCoordinates(logging.Filter):
    """Rewrites the record's message and args; never drops a record."""

    def filter(self, record: logging.LogRecord) -> bool:
        if isinstance(record.msg, str):
            record.msg = redact(record.msg)
        if isinstance(record.args, tuple):
            record.args = tuple(redact(a) if isinstance(a, str) else a for a in record.args)
        return True


def install(*logger_names: str) -> None:
    """Attach the filter to uvicorn's access log (and any extra loggers named)."""
    for name in ("uvicorn.access", *logger_names):
        logger = logging.getLogger(name)
        if not any(isinstance(f, RedactCoordinates) for f in logger.filters):
            logger.addFilter(RedactCoordinates())
