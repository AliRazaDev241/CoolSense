"""AC settings services - upsert logic for user-facing AC control changes"""
from decimal import Decimal
from typing import List, Optional
from sqlalchemy.orm import Session
from fastapi import HTTPException, status
from models import ACSettings, AC, Floor, Member, User, Device
from schema import ACSettingsBulkUpdate
from services import notifications as notifications_service
from services import device as device_service

DEFAULTS = {
    "is_power_on": False,
    "temperature": 24.0,
    "fan_speed": "auto",
    "mode": "cool",
    "swing_enabled": False,
    "eco_mode": False,
}

# Human-readable labels for the notification message — keys match
# ACSettingsBulkUpdate's field names (excluding is_power_on, which gets
# its own ON/OFF phrasing since it's a per-device toggle, not a literal
# set-value like the others).
FIELD_LABELS = {
    "temperature": "temperature",
    "fan_speed": "fan speed",
    "mode": "mode",
    "swing_enabled": "swing",
    "eco_mode": "eco mode",
}


def _join_names(names: list[str], max_shown: int = 3) -> str:
    if not names:
        return ""
    if len(names) <= max_shown:
        return ", ".join(names)
    shown = ", ".join(names[:max_shown])
    return f"{shown} and {len(names) - max_shown} more"


def _build_change_message(
    updated_rows: List[ACSettings], changes: dict, db: Session
) -> str:
    """
    Builds a specific message from each AC's actual final state, not just
    the list of field names that were touched — e.g. "turned ON Living
    Room AC" rather than "changed power". is_power_on gets ON/OFF
    phrasing per its *resolved* state (it's a toggle, so a bulk update
    can leave different ACs in different final states); every other
    field is a literal set-value, identical across all updated ACs.
    """
    ac_ids = [row.ac_id for row in updated_rows]
    names_by_id = {
        row.id: row.device_name
        for row in db.query(AC).filter(AC.id.in_(ac_ids)).all()
    }

    def name_for(ac_id: int) -> str:
        return names_by_id.get(ac_id, f"AC {ac_id}")

    parts: list[str] = []

    if "is_power_on" in changes:
        on_names = [name_for(r.ac_id) for r in updated_rows if r.is_power_on]
        off_names = [name_for(r.ac_id) for r in updated_rows if not r.is_power_on]
        if on_names:
            parts.append(f"turned ON {_join_names(on_names)}")
        if off_names:
            parts.append(f"turned OFF {_join_names(off_names)}")

    literal_fields = [f for f in changes if f != "is_power_on"]
    if literal_fields:
        all_names = _join_names([name_for(ac_id) for ac_id in ac_ids])
        readable = []
        for field in literal_fields:
            label = FIELD_LABELS.get(field, field)
            value = changes[field]
            if field == "temperature":
                readable.append(f"{label} to {value}°C")
            else:
                readable.append(f"{label} to {value}")
        parts.append(f"set {', '.join(readable)} for {all_names}")

    return "; ".join(parts) if parts else "updated settings"


def _get_building_id_for_acs(ac_ids: List[int], db: Session) -> Optional[int]:
    """
    Any single ac_id works — every id in a bulk update is guaranteed to
    belong to the same building already, enforced upstream by
    resolve_building_id_from_ac_settings_bulk (the router's RBAC
    dependency) before this service function is ever reached.
    """
    return (
        db.query(Floor.building_id)
        .join(AC, AC.floor_id == Floor.id)
        .filter(AC.id == ac_ids[0])
        .scalar()
    )


def _notify_building_of_ac_change(
    building_id: int,
    updated_rows: List[ACSettings],
    changes: dict,
    actor: User,
    db: Session,
) -> None:
    """
    Best-effort: notify every other active member of the building
    (managers and members both — not just the manager, unlike the
    member-join notification) with a specific description of what
    changed, checking each recipient's own ac_control_alerts toggle
    individually. Wrapped so a notification failure can never look like
    the settings update itself failed — this runs after the real update
    has already committed.
    """
    try:
        members = (
            db.query(Member)
            .filter(
                Member.building_id == building_id,
                Member.is_active == True,
                Member.user_id != actor.id,
            )
            .all()
        )
        print(f"AC_NOTIFY: building_id={building_id}, found {len(members)} other member(s)")
        if not members:
            return

        message = f"{actor.username} {_build_change_message(updated_rows, changes, db)}."
        print(f"AC_NOTIFY: message = {message}")

        for member in members:
            recipient = db.query(User).filter(User.id == member.user_id).first()
            if not recipient:
                print(f"AC_NOTIFY: no User found for member.user_id={member.user_id}")
                continue

            preferences = notifications_service.get_preferences(recipient, db)
            print(f"AC_NOTIFY: recipient={recipient.id} preferences={preferences}")
            if not preferences.get("ac_control_alerts", True):
                print(f"AC_NOTIFY: recipient={recipient.id} has ac_control_alerts OFF, skipping")
                continue

            notifications_service.create_notification(
                user_id=recipient.id,
                notification_type="ac_control_alerts",
                title="AC settings changed",
                message=message,
                db=db,
            )
            print(f"AC_NOTIFY: created notification for recipient={recipient.id}")
    except Exception as e:
        import traceback
        print(f"AC_NOTIFY: EXCEPTION: {e}")
        traceback.print_exc()


def upsert_ac_settings_bulk(
    update_data: ACSettingsBulkUpdate, current_user: User, db: Session
) -> dict:
    """Apply the same settings change to every ac_id in update_data.ac_ids.
    Each AC has its own physical ESP32, so delivery is attempted and
    committed/rolled back INDEPENDENTLY per AC — one AC's device being
    unreachable no longer blocks or reverts the others (previous
    behavior was all-or-nothing for the whole batch; that's gone now
    that per-device delivery can fail independently)."""

    if not update_data.ac_ids:
        raise HTTPException(status_code=404, detail="No AC ids provided")

    changes = update_data.model_dump(exclude_unset=True, exclude={"ac_ids"})

    committed_rows: List[ACSettings] = []
    results: List[dict] = []

    for ac_id in update_data.ac_ids:
        # Each AC gets its own mini-transaction: apply in-memory, attempt
        # device delivery, then commit or rollback based on that AC's
        # own outcome only.
        settings_row = db.query(ACSettings).filter(ACSettings.ac_id == ac_id).first()
        is_new_row = settings_row is None
        if is_new_row:
            settings_row = ACSettings(ac_id=ac_id, **DEFAULTS)
            db.add(settings_row)
            db.flush()

        # Snapshot previous values so a failed delivery can be reverted
        # in-memory without a full re-query.
        previous_values = {field: getattr(settings_row, field) for field in changes}

        for field, value in changes.items():
            if field == "is_power_on":
                setattr(settings_row, field, not settings_row.is_power_on)
            else:
                setattr(settings_row, field, value)

        # Device lookup — an AC with no linked device can't receive a
        # command at all; treat that the same as "no_communication"
        # rather than a different error path.
        device = db.query(Device).filter(Device.ac_id == ac_id).first()

        if device is None:
            executed, delivery_status, detail = False, "no_communication", "AC has no linked device"
        else:
            executed, delivery_status, detail = device_service.send_command_to_device(device, changes)

        if executed:
            try:
                db.commit()
                db.refresh(settings_row)
                committed_rows.append(settings_row)
            except Exception:
                db.rollback()
                executed = False
                delivery_status = "failed"
                detail = "DB commit failed after device confirmed execution"
        else:
            # Revert in-memory changes and roll back — nothing for this
            # AC should persist since the device never confirmed it.
            db.rollback()
            if is_new_row:
                # The flushed-but-uncommitted default row is gone after
                # rollback too; nothing further to clean up.
                pass
            else:
                for field, value in previous_values.items():
                    setattr(settings_row, field, value)

        results.append({
            "ac_id": ac_id,
            "committed": executed,
            "delivery_status": delivery_status,
            "detail": detail,
        })

    # Notification stays best-effort and only fires for ACs that
    # actually committed — no point notifying the building of a change
    # that never actually happened.
    if committed_rows:
        committed_ac_ids = [row.ac_id for row in committed_rows]
        building_id = _get_building_id_for_acs(committed_ac_ids, db)
        if building_id is not None:
            _notify_building_of_ac_change(building_id, committed_rows, changes, current_user, db)

    return {"updated": committed_rows, "results": results}


TEMP_STEP = 1.0  # or whatever your UI step size is

def get_ac_settings_aggregate(ac_ids: list[int], db: Session) -> dict:
    rows = db.query(ACSettings).filter(ACSettings.ac_id.in_(ac_ids)).all()

    # Symmetry with upsert_ac_settings_bulk: an AC that's never been
    # controlled has no row yet. Rather than 404ing (which permanently
    # blocks the remote — GET fails, so settings never populates client
    # side, so the button that would've created the row via PATCH never
    # fires either — chicken-and-egg), lazily create defaults here too.
    existing_ids = {r.ac_id for r in rows}
    missing_ids = set(ac_ids) - existing_ids
    if missing_ids:
        new_rows = [ACSettings(ac_id=ac_id, **DEFAULTS) for ac_id in missing_ids]
        db.add_all(new_rows)
        db.commit()
        for row in new_rows:
            db.refresh(row)
        rows = rows + new_rows

    def agg(field):
        values = {getattr(r, field) for r in rows}
        is_mixed = len(values) > 1
        value = None if is_mixed else values.pop()
        if isinstance(value, Decimal):
            value = float(value)
        return {"value": value, "is_mixed": is_mixed}

    avg_temp = float(sum(r.temperature for r in rows)) / len(rows)
    anchor = round(avg_temp / TEMP_STEP) * TEMP_STEP

    return {
        "is_power_on": agg("is_power_on"),
        "temperature": agg("temperature"),
        "fan_speed": agg("fan_speed"),
        "mode": agg("mode"),
        "swing_enabled": agg("swing_enabled"),
        "eco_mode": agg("eco_mode"),
        "temperature_anchor": anchor,
    }

def get_ac_settings_single(ac_id: int, db: Session) -> ACSettings:
    """Fetch the current settings row for a single AC."""
    settings_row = db.query(ACSettings).filter(ACSettings.ac_id == ac_id).first()
    if not settings_row:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="This AC has no settings yet (setup not completed)",
        )
    return settings_row