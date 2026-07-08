"""Initialized FastAPI app and includes all routers"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from routers import (
    auth,
    building,
    invite,
    member,
)

app = FastAPI(title="CoolSense")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:8080"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


@app.get("/")
def root():
    return {"message": "CoolSense API is running"}


app.include_router(auth.router)
app.include_router(building.router)
app.include_router(invite.router)
app.include_router(member.router)
