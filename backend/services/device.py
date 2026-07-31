"""Device business/DB logic. No logging here — routers/devices.py handles that."""

from datetime import datetime, timezone
from typing import Optional

from fastapi import HTTPException
from sqlalchemy.orm import Session

import models
import schema


def initialize_device(db: Session, secret_key: str, invite_code: Optional[str]) -> models.Device:
    device = db.query(models.Device).filter(models.Device.secret_key == secret_key).first()
    now = datetime.now(timezone.utc)

    if device is None:
        # First-ever call from this secret_key — invite_code establishes
        # the device's identity going forward, so it's mandatory here.
        if not invite_code:
            raise HTTPException(
                status_code=400,
                detail="invite_code is required when registering a new device",
            )
        device = models.Device(
            secret_key=secret_key,
            invite_code=invite_code,
            status="unclaimed",
            is_online=True,
            last_seen_at=now,
        )
        db.add(device)

    elif device.status == "unclaimed":
        # (secret_key, invite_code) together verify identity while unclaimed —
        # the ESP resends the same invite_code every call until claimed.
        if invite_code != device.invite_code:
            raise HTTPException(
                status_code=401,
                detail="invite_code does not match this device's records",
            )
        device.is_online = True
        device.last_seen_at = now

    else:
        # Already claimed — ESP has stopped sending invite_code, nothing to
        # verify against it. Just record the check-in.
        device.is_online = True
        device.last_seen_at = now

    try:
        db.commit()
        db.refresh(device)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to initialize device")

    if device.ac_id is None:
        # Not linked yet — ESP should stay in pairing mode and keep sending invite_code.
        raise HTTPException(status_code=404, detail="Device not linked to any AC")

    return device


def link_device_to_ac(db: Session, link_data: schema.DeviceLinkRequest) -> tuple[models.Device, models.AC]:
    device = (
        db.query(models.Device)
        .filter(
            models.Device.invite_code == link_data.invite_code,
            models.Device.status == "unclaimed",
        )
        .first()
    )
    if device is None:
        raise HTTPException(status_code=400, detail="Invalid or unrecognized pairing code")

    ac = db.query(models.AC).filter(models.AC.id == link_data.ac_id).first()
    if ac is None:
        raise HTTPException(status_code=404, detail="AC not found")

    already_linked = (
        db.query(models.Device)
        .filter(models.Device.ac_id == link_data.ac_id, models.Device.status == "claimed")
        .first()
    )
    if already_linked is not None:
        raise HTTPException(status_code=400, detail="This AC already has a linked device")

    device.ac_id = link_data.ac_id
    device.status = "claimed"
    device.invite_code = None  # no longer needed; ESP stops sending it once claimed
    ac.is_setup_complete = True

    try:
        db.commit()
        db.refresh(device)
        db.refresh(ac)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to link device to AC")

    return device, ac