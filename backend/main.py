"""Initialized FastAPI app and includes all routers"""
import traceback
import core.firebase
from contextlib import asynccontextmanager
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from core.scheduler import start_scheduler, stop_scheduler
from core.logger import get_logger

app_logger = get_logger("app")
@asynccontextmanager
async def lifespan(app: FastAPI):
    start_scheduler()
    yield
    stop_scheduler()

app = FastAPI(title="CoolSense", lifespan=lifespan)
# ==========================
# CORS CONFIGURATION
# ==========================
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.exception_handler(Exception)
async def unhandled_exception_handler(request: Request, exc: Exception):
    app_logger.critical(
        "Unhandled exception on %s %s: %s\n%s",
        request.method,
        request.url.path,
        exc,
        traceback.format_exc(),
    )
    return JSONResponse(
        status_code=500,
        content={"detail": "Internal server error"},
    )
# ==========================
# ROOT TEST API
# ==========================
@app.get("/")
def root():
    return {"message": "CoolSense API is running"}

@app.get("/test-critical-error")
def test_critical_error():
    raise ValueError("This is a deliberate test error for admin alerts")



# ==========================
# ROUTERS
# ==========================
from routers import (
    auth,
    building,
    floor,
    group,
    ac,
    ac_settings,
    sensor_readings,
    invite,
    member,
    stats,
    schedule,
    technician,
    analytics,
    logs,
    device,
    notifications,
    brands,
    device_health,
)


app.include_router(auth.router)
app.include_router(building.router)
app.include_router(floor.router)
app.include_router(ac.router)
app.include_router(group.router)
app.include_router(ac_settings.router)
app.include_router(sensor_readings.router)
app.include_router(invite.router)
app.include_router(member.router)
app.include_router(stats.router)
app.include_router(schedule.router)
app.include_router(technician.router)
app.include_router(analytics.router)
app.include_router(logs.router)
app.include_router(device.router)
app.include_router(notifications.router)
app.include_router(brands.router)
app.include_router(device_health.router)


