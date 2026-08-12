"""Notification services — preference toggles (role-aware defaults + overrides)
and notification records (the actual in-app feed)."""
from sqlalchemy.orm import Session
from fastapi import HTTPException

from core.logger import get_logger
from models import User, NotificationPreference, Notification, DeviceToken
from services.auth import resolve_user_context
from core.firebase import send_push_to_tokens

logger = get_logger(__name__)

DEFAULT_PREFERENCES_BY_TIER: dict[str, dict[str, bool]] = {
    "admin": {
        "error_alerts": True,
        "device_health_alerts": True,
        "technician_activity": True,
    },
    "manager": {
        "push_notifications": True,
        "schedule_alerts": True,
        "ac_control_alerts": True,
        "member_join_alerts": True,
    },
    "member": {
        "push_notifications": True,
        "schedule_alerts": True,
        "ac_control_alerts": True,
    },
}


def _get_or_create_row(user_id: int, db: Session) -> NotificationPreference:
    row = (
        db.query(NotificationPreference)
        .filter(NotificationPreference.user_id == user_id)
        .first()
    )
    if row is None:
        row = NotificationPreference(user_id=user_id, preferences={})
        db.add(row)
        db.commit()
        db.refresh(row)
    return row


def get_preferences(user: User, db: Session) -> dict[str, bool]:
    """
    Returns this user's notification preferences, merging their tier's
    defaults with any stored overrides. Keys not valid for the user's
    current tier (e.g. left over from a role change) are dropped rather
    than returned, so the frontend never sees a toggle it can't display.
    """
    context = resolve_user_context(user, db)
    tier = context["tier"]
    defaults = DEFAULT_PREFERENCES_BY_TIER.get(tier, {})

    row = (
        db.query(NotificationPreference)
        .filter(NotificationPreference.user_id == user.id)
        .first()
    )
    stored = row.preferences if row else {}

    return {key: stored.get(key, default) for key, default in defaults.items()}


def update_preferences(user: User, updates: dict[str, bool], db: Session) -> dict[str, bool]:
    """
    Applies a partial update (only keys being changed) and returns the
    full merged set. Rejects keys that aren't valid for the user's tier —
    e.g. a Member can't set 'member_join_alerts'.
    """
    context = resolve_user_context(user, db)
    tier = context["tier"]
    defaults = DEFAULT_PREFERENCES_BY_TIER.get(tier, {})

    invalid_keys = set(updates) - set(defaults)
    if invalid_keys:
        raise HTTPException(
            422, f"Unknown preference key(s) for your role: {sorted(invalid_keys)}"
        )

    row = _get_or_create_row(user.id, db)
    merged_stored = {**(row.preferences or {}), **updates}
    row.preferences = merged_stored
    db.commit()
    db.refresh(row)

    logger.info(f"User {user.id} updated notification preferences: {updates}")

    return {key: merged_stored.get(key, default) for key, default in defaults.items()}

def create_notification(
    user_id: int, notification_type: str, title: str, message: str, db: Session
) -> Notification:
    notification = Notification(
        user_id=user_id,
        type=notification_type,
        title=title,
        message=message,
    )
    db.add(notification)
    db.commit()
    db.refresh(notification)
    logger.info(f"Notification created for user {user_id}: {notification_type}")
    _maybe_send_push(user_id, notification_type, title, message, db)
    return notification


def get_notifications(
    user: User, db: Session, unread_only: bool = False, limit: int = 50
) -> dict:
    """Returns this user's notifications, most recent first, plus an unread count."""
    query = db.query(Notification).filter(Notification.user_id == user.id)
    if unread_only:
        query = query.filter(Notification.is_read == False)

    notifications = (
        query.order_by(Notification.created_at.desc()).limit(limit).all()
    )
    unread_count = (
        db.query(Notification)
        .filter(Notification.user_id == user.id, Notification.is_read == False)
        .count()
    )

    return {"notifications": notifications, "unread_count": unread_count}


def mark_as_read(notification_id: int, user: User, db: Session) -> Notification:
    """Marks one notification as read. 404s if it doesn't exist or isn't this user's."""
    notification = (
        db.query(Notification)
        .filter(Notification.id == notification_id, Notification.user_id == user.id)
        .first()
    )
    if not notification:
        raise HTTPException(404, "Notification not found")

    notification.is_read = True
    db.commit()
    db.refresh(notification)
    return notification


def mark_all_as_read(user: User, db: Session) -> int:
    """Marks every unread notification as read. Returns how many were updated."""
    updated = (
        db.query(Notification)
        .filter(Notification.user_id == user.id, Notification.is_read == False)
        .update({"is_read": True})
    )
    db.commit()
    logger.info(f"User {user.id} marked {updated} notification(s) as read")
    return updated


def delete_all_notifications(user: User, db: Session) -> int:
    """Permanently deletes every notification for this user. Returns how many were deleted."""
    deleted = (
        db.query(Notification)
        .filter(Notification.user_id == user.id)
        .delete()
    )
    db.commit()
    logger.info(f"User {user.id} cleared {deleted} notification(s)")
    return deleted

def register_device_token(user_id: int, fcm_token: str, platform: str | None, db: Session) -> DeviceToken:
    """Upsert — if this token is already registered (device reused across
    accounts), reassign it to the current user instead of duplicating."""
    row = db.query(DeviceToken).filter(DeviceToken.fcm_token == fcm_token).first()
    if row:
        row.user_id = user_id
        row.platform = platform or row.platform
    else:
        row = DeviceToken(user_id=user_id, fcm_token=fcm_token, platform=platform)
        db.add(row)
    db.commit()
    db.refresh(row)
    return row


def unregister_device_token(fcm_token: str, db: Session) -> None:
    """Call on logout so a shared/reused device stops getting push for
    the account that just signed out."""
    db.query(DeviceToken).filter(DeviceToken.fcm_token == fcm_token).delete()
    db.commit()


def _get_tokens_for_user(user_id: int, db: Session) -> list[str]:
    return [
        row.fcm_token
        for row in db.query(DeviceToken.fcm_token).filter(DeviceToken.user_id == user_id).all()
    ]


def _maybe_send_push(
    user_id: int, notification_type: str, title: str, message: str, db: Session
) -> None:
    """Fires an actual FCM push only if the user's master 'push_notifications'
    toggle is on AND the specific alert type isn't individually disabled.
    Never raises — a push failure must not roll back the in-app notification
    that's already committed."""
    user = db.query(User).filter(User.id == user_id).first()
    if not user:
        return

    prefs = get_preferences(user, db)
    if not prefs.get("push_notifications", False):
        return
    if notification_type in prefs and not prefs[notification_type]:
        return

    tokens = _get_tokens_for_user(user_id, db)
    if not tokens:
        return

    try:
        invalid_tokens = send_push_to_tokens(tokens, title, message, data={"type": notification_type})
        if invalid_tokens:
            db.query(DeviceToken).filter(DeviceToken.fcm_token.in_(invalid_tokens)).delete(
                synchronize_session=False
            )
            db.commit()
    except Exception as e:
        logger.warning(f"Push send failed for user {user_id}: {e}")