"""AC settings services - upsert logic for user-facing AC control changes"""
from decimal import Decimal
from typing import List
from sqlalchemy.orm import Session
from fastapi import HTTPException, status
from models import ACSettings
from schema import ACSettingsBulkUpdate

DEFAULTS = {
    "is_power_on": False,
    "temperature": 24.0,
    "fan_speed": "auto",
    "mode": "cool",
    "swing_enabled": False,
    "eco_mode": False,
}


def upsert_ac_settings_bulk(
    update_data: ACSettingsBulkUpdate, db: Session
) -> List[ACSettings]:
    """
    Apply the same settings change to every ac_id in update_data.ac_ids.
    Creates a default row first for any AC missing one. Single transaction:
    if any row fails, the whole batch rolls back (all-or-nothing for a remote button press).
    """
    if not update_data.ac_ids:
        raise HTTPException(status_code=404, detail="No AC ids provided")

    changes = update_data.model_dump(exclude_unset=True, exclude={"ac_ids"})
    
    updated_rows = []
    try:
        for ac_id in update_data.ac_ids:
            settings_row = db.query(ACSettings).filter(ACSettings.ac_id == ac_id).first()
            if not settings_row:
                settings_row = ACSettings(ac_id=ac_id, **DEFAULTS)
                db.add(settings_row)
                db.flush()
            for field, value in changes.items():
                if field == "is_power_on":
                    setattr(settings_row, field, not settings_row.is_power_on)
                else:
                    setattr(settings_row, field, value)
            updated_rows.append(settings_row)
        db.commit()
        for row in updated_rows:
            db.refresh(row)
    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to update AC settings",
        )
    return updated_rows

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