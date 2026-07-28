# """Initialized FastAPI app and includes all routers"""

# from fastapi import FastAPI
# from fastapi.middleware.cors import CORSMiddleware
# from routers import (
#     auth,
#     building,
#     floor,
#     group,
#     ac,
#     ac_settings,
#     sensor_readings,
#     invite,
#     member,
#     stats,
#     schedule,
#     technician,
#     analytics,
#     logs,
# )

# app = FastAPI(title="CoolSense")

# app.add_middleware(
#     CORSMiddleware,
#     allow_origins=["http://localhost:8080"],
#     allow_credentials=True,
#     allow_methods=["*"],
#     allow_headers=["*"],
# )


# @app.get("/")
# def root():
#     return {"message": "CoolSense API is running"}


# app.include_router(auth.router)
# app.include_router(building.router)
# app.include_router(floor.router)
# app.include_router(ac.router)
# app.include_router(group.router)
# app.include_router(ac_settings.router)
# app.include_router(sensor_readings.router)
# app.include_router(invite.router)
# app.include_router(member.router)
# app.include_router(stats.router)
# app.include_router(schedule.router)
# app.include_router(technician.router)
# app.include_router(analytics.router)
# app.include_router(logs.router)








"""Initialized FastAPI app and includes all routers"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware


app = FastAPI(title="CoolSense")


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


# ==========================
# ROOT TEST API
# ==========================
@app.get("/")
def root():
    return {"message": "CoolSense API is running"}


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