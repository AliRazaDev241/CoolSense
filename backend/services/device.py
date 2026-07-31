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
        # First-ever call from this secret_key.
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
        # Still pairing — accept and store whatever invite_code the ESP sends
        # this time. It's expected to change call-to-call; secret_key alone
        # is the device's identity here, invite_code is just the current OTP.
        if not invite_code:
            raise HTTPException(
                status_code=400,
                detail="invite_code is required while device is unclaimed",
            )
        device.invite_code = invite_code
        device.is_online = True
        device.last_seen_at = now

    else:
        # Already claimed — ESP has stopped sending invite_code, nothing to
        # verify or update on it. Just record the check-in.
        device.is_online = True
        device.last_seen_at = now

    try:
        db.commit()
        db.refresh(device)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to initialize device")

    if device.ac_id is None:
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


def record_sensor_reading(db: Session, payload: schema.SensorReadingCreate) -> models.SensorReading:
    device = db.query(models.Device).filter(models.Device.secret_key == payload.secret_key).first()
    if device is None:
        raise HTTPException(status_code=404, detail="Device not found")

    if device.status != "claimed" or device.ac_id is None:
        raise HTTPException(status_code=403, detail="Device is not claimed to an AC")

    now = datetime.now(timezone.utc)

    reading = models.SensorReading(
        device_id=device.id,
        surrounding_temperature=payload.surrounding_temperature,
        room_humidity=payload.room_humidity,
        power_usage=payload.power_usage,
        energy_usage=payload.energy_usage,
        current_consumption=payload.current_consumption,
        voltage=payload.voltage,
        hardware_power_on=payload.hardware_power_on,
    )
    db.add(reading)

    # Sensor-reading calls are the post-claim heartbeat — /device/initialize
    # is only used pre-claim, so this is the only place last_seen_at/is_online
    # get refreshed once a device is linked to an AC.
    device.last_seen_at = now
    device.is_online = True

    try:
        db.commit()
        db.refresh(reading)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to record sensor reading")

    return reading