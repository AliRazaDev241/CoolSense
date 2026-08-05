"""API endpoints for per-user notification preferences"""
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias

from core.db import get_db
from core.auth import get_current_user
from core.logger import get_logger
import schema
import models
from services import notifications as notifications_service

logger = get_logger(__name__)
router = APIRouter(prefix="/notifications", tags=["Notifications"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]


@router.get("/preferences", response_model=schema.NotificationPreferencesResponse)
def get_preferences(current_user: CurrentUser, db: DbSession):
    """Get the current user's notification preferences, defaulted per their tier."""
    data = notifications_service.get_preferences(current_user, db)
    logger.info("User %s viewed notification preferences", current_user.id)
    return {"preferences": data}


@router.patch("/preferences", response_model=schema.NotificationPreferencesResponse)
def update_preferences(
    payload: schema.NotificationPreferencesUpdate,
    current_user: CurrentUser,
    db: DbSession,
):
    """Partial update — only send the keys being changed."""
    data = notifications_service.update_preferences(current_user, payload.preferences, db)
    logger.info("User %s updated notification preferences", current_user.id)
    return {"preferences": data}