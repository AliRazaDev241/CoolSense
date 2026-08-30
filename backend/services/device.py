"""Device business/DB logic. No logging here — routers/devices.py handles that."""

from datetime import datetime, timezone
from typing import Optional

from fastapi import HTTPException
from sqlalchemy.orm import Session

import models
import schema
from core.connection_manager import connection_manager


def initialize_device(
    db: Session, secret_key: str, invite_code: Optional[str]
) -> tuple[models.Device, Optional[models.Brand], list[models.IRCode]]:
    device = db.query(models.Device).filter(models.Device.secret_key == secret_key).first()
    now = datetime.now(timezone.utc)

    if device is None:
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
        if not invite_code:
            raise HTTPException(
                status_code=400,
                detail="invite_code is required while device is unclaimed",
            )
        device.invite_code = invite_code
        device.is_online = True
        device.last_seen_at = now

    else:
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

    brand: Optional[models.Brand] = None
    ir_codes: list[models.IRCode] = []

    ac = db.query(models.AC).filter(models.AC.id == device.ac_id).first()
    if ac is not None:
        brand = db.query(models.Brand).filter(models.Brand.id == ac.brand_id).first()
        if brand is not None:
            ir_codes = (
                db.query(models.IRCode)
                .filter(models.IRCode.brand_id == brand.id)
                .all()
            )

    return device, brand, ir_codes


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
    device.invite_code = None
    ac.is_setup_complete = True

    try:
        db.commit()
        db.refresh(device)
        db.refresh(ac)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to link device to AC")

    _push_link_confirmation(db, device, ac)

    return device, ac


def _push_link_confirmation(db: Session, device: models.Device, ac: models.AC) -> None:
    """Best-effort: the ESP should already have its WebSocket open (it
    opens at first /device/initialize, pre-claim, per the resolved
    design) — push the link confirmation + brand/IR codes immediately
    instead of making it wait for its next ~60s poll. Wrapped so a push
    failure never surfaces as a /device/link failure: the DB link above
    already committed and is the source of truth. If the push doesn't
    land (ESP momentarily disconnected), it still picks up the link on
    its next /device/initialize call or WS reconnect."""
    try:
        brand = db.query(models.Brand).filter(models.Brand.id == ac.brand_id).first()
        ir_codes = []
        if brand is not None:
            ir_codes = (
                db.query(models.IRCode)
                .filter(models.IRCode.brand_id == brand.id)
                .all()
            )

        payload = {
            "type": "linked",
            "ac_id": ac.id,
            "brand_id": brand.id if brand else None,
            "brand_name": brand.brand_name if brand else None,
            "ir_codes": [
                {
                    "command_name": c.command_name,
                    "raw_data": c.raw_data,
                    "protocol": c.protocol,
                    "frequency": c.frequency,
                    "is_verified": c.is_verified,
                }
                for c in ir_codes
            ],
        }
        connection_manager.push_sync(device.id, payload)
    except Exception:
        pass


def record_sensor_reading(db: Session, payload: schema.SensorReadingCreate) -> tuple[models.SensorReading, models.Device]:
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

    device.last_seen_at = now
    device.is_online = True

    try:
        db.commit()
        db.refresh(reading)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to record sensor reading")

    return reading, device


DEFAULTS = {
    "is_power_on": False,
    "temperature": 24.0,
    "fan_speed": "auto",
    "mode": "cool",
    "swing_enabled": False,
    "eco_mode": False,
}


def report_detected_command(
    db: Session, payload: schema.DeviceReportStateRequest
) -> int:
    device = db.query(models.Device).filter(models.Device.secret_key == payload.secret_key).first()
    if device is None:
        raise HTTPException(status_code=404, detail="Device not found")

    if device.status != "claimed" or device.ac_id is None:
        raise HTTPException(status_code=403, detail="Device is not claimed to an AC")

    settings = db.query(models.ACSettings).filter(models.ACSettings.ac_id == device.ac_id).first()
    if settings is None:
        settings = models.ACSettings(ac_id=device.ac_id, **DEFAULTS)
        db.add(settings)
        db.flush()

    changes = payload.model_dump(exclude_unset=True, exclude={"secret_key"})
    for field, value in changes.items():
        if value is not None:
            setattr(settings, field, value)

    device.last_seen_at = datetime.now(timezone.utc)
    device.is_online = True

    try:
        db.commit()
        db.refresh(settings)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to record detected command")

    return settings.ac_id


def send_command_to_device(device: models.Device, changes: dict) -> tuple[bool, str, Optional[str]]:
    """Push a settings change to the physical ESP32 over its live
    WebSocket connection. Replaces the old HTTP-stub — Device still has
    no ip_address field, which is fine now: the backend never dials out
    to the device, the ESP holds the connection open instead. Call site
    (services/ac_settings.py) is unchanged; it already expects this
    exact (executed, delivery_status, detail) return shape."""
    return connection_manager.send_command_sync(device.id, changes)