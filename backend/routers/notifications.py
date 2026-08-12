"""API endpoints for per-user notification preferences and the in-app notification feed"""
from fastapi import APIRouter, Depends, Query, status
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


@router.get("", response_model=schema.NotificationListResponse)
def list_notifications(
    current_user: CurrentUser,
    db: DbSession,
    unread_only: bool = Query(False),
    limit: int = Query(50, ge=1, le=200),
):
    """List this user's notifications, most recent first, plus an unread count for the bell badge."""
    data = notifications_service.get_notifications(current_user, db, unread_only, limit)
    logger.info("User %s fetched notifications (unread_only=%s)", current_user.id, unread_only)
    return data


@router.patch("/{notification_id}/read", response_model=schema.NotificationResponse)
def mark_notification_read(notification_id: int, current_user: CurrentUser, db: DbSession):
    """Mark a single notification as read."""
    notification = notifications_service.mark_as_read(notification_id, current_user, db)
    logger.info("User %s marked notification %s as read", current_user.id, notification_id)
    return notification


@router.patch("/read-all")
def mark_all_notifications_read(current_user: CurrentUser, db: DbSession):
    """Mark every unread notification as read for this user."""
    count = notifications_service.mark_all_as_read(current_user, db)
    logger.info("User %s marked %s notification(s) as read", current_user.id, count)
    return {"marked_read": count}


@router.delete("")
def clear_all_notifications(current_user: CurrentUser, db: DbSession):
    """Permanently delete every notification for this user."""
    count = notifications_service.delete_all_notifications(current_user, db)
    logger.info("User %s cleared %s notification(s)", current_user.id, count)
    return {"deleted": count}

@router.post("/device-token", status_code=status.HTTP_204_NO_CONTENT)
def register_device_token(
    payload: schema.DeviceTokenRegister, current_user: CurrentUser, db: DbSession
):
    """Register (or reassign) this device's FCM token to the logged-in user."""
    notifications_service.register_device_token(current_user.id, payload.fcm_token, payload.platform, db)
    logger.info("User %s registered a device token", current_user.id)


@router.delete("/device-token", status_code=status.HTTP_204_NO_CONTENT)
def unregister_device_token(fcm_token: str, current_user: CurrentUser, db: DbSession):
    """Unregister a device token — call this on logout."""
    notifications_service.unregister_device_token(fcm_token, db)
    logger.info("User %s unregistered a device token", current_user.id)