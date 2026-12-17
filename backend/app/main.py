import asyncio
from contextlib import asynccontextmanager, suppress

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from sqlalchemy import text
from sqlalchemy.exc import SQLAlchemyError

from app import __version__
from app.core import errors, log_redaction
from app.core.config import get_settings
from app.core.db import DbSession
from app.modules.assistant.router import admin as assistant_admin_router
from app.modules.assistant.router import router as assistant_router
from app.modules.auth.deletion import purge_expired_accounts_periodically
from app.modules.auth.router import router as auth_router
from app.modules.devices.router import router as devices_router
from app.modules.insights.router import router as insights_router
from app.modules.invites.router import admin as invites_admin_router
from app.modules.invites.router import public as invites_router
from app.modules.job_requests.router import driver as driver_requests_router
from app.modules.job_requests.router import router as job_requests_router
from app.modules.mechanics.router import admin as admin_router
from app.modules.mechanics.router import router as mechanics_router
from app.modules.reminders.router import prompts as minder_prompts_router
from app.modules.reminders.router import router as reminders_router
from app.modules.service_logs.router import router as service_logs_router
from app.modules.staff.router import admin as staff_admin_router
from app.modules.staff.router import public as staff_invites_router
from app.modules.ussd.retention import purge_periodically as purge_ussd_periodically
from app.modules.ussd.router import router as ussd_router
from app.modules.vehicles.router import router as vehicles_router


@asynccontextmanager
async def lifespan(_app: FastAPI):
    tasks = [
        asyncio.create_task(purge_expired_accounts_periodically()),
        asyncio.create_task(purge_ussd_periodically()),  # NFR-06 retention
    ]
    try:
        yield
    finally:
        for task in tasks:
            task.cancel()
            with suppress(asyncio.CancelledError):
                await task


app = FastAPI(
    lifespan=lifespan,
    title="Nkenten AutoCare API",
    version=__version__,
    description="Contract v1. Routes under /api/v1 are stubs returning example data "
    "until their issues land (#49, #50, #82, #44, #45). See docs/api/contract.md.",
)
errors.install(app)
log_redaction.install()  # MT-15: lat/lng never reach the access log
for r in (
    auth_router,
    devices_router,
    vehicles_router,
    service_logs_router,
    reminders_router,
    minder_prompts_router,
    mechanics_router,
    job_requests_router,
    driver_requests_router,
    invites_router,
    invites_admin_router,
    admin_router,
    staff_admin_router,
    staff_invites_router,
    insights_router,
    ussd_router,
    assistant_router,
    assistant_admin_router,
):
    app.include_router(r, prefix="/api/v1")

app.add_middleware(
    CORSMiddleware,
    allow_origins=get_settings().cors_origins,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/api/health", tags=["health"])
def health(db: DbSession) -> JSONResponse:
    try:
        db.execute(text("SELECT 1"))
        db_status = "ok"
    except SQLAlchemyError:
        db_status = "error"
    ok = db_status == "ok"
    return JSONResponse(
        status_code=200 if ok else 503,
        content={"status": "ok" if ok else "degraded", "version": __version__, "db": db_status},
    )
