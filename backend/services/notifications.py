"""Notification preference services — role-aware defaults merged with stored overrides"""
from sqlalchemy.orm import Session

from core.logger import get_logger
from models import User, NotificationPreference
from services.auth import resolve_user_context

logger = get_logger(__name__)

# Default toggle set per tier — matches the mockup screens exactly.
# NOTE: Technician has no dedicated mockup yet; reusing Member's set as a
# placeholder. Update this if Technician gets its own toggle screen later.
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
    "technician": {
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
        from fastapi import HTTPException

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