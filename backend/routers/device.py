"""HTTP layer for device pairing/init. No DB queries here — see services/devices.py."""

from fastapi import APIRouter, Depends
from fastapi.exceptions import HTTPException
from sqlalchemy.orm import Session

from core.db import get_db
from core.logger import get_logger
from core.rbac import require_permission
from core.resource_resolver import resolve_building_id_from_device_link  # adjust import path to wherever you put it
import models
import schema
from services import device as device_service

router = APIRouter(prefix="/device", tags=["Device"])
logger = get_logger("device")


@router.post("/initialize", response_model=schema.DeviceInitializationResponse)
def initialize_device(payload: schema.DeviceInitializationRequest, db: Session = Depends(get_db)):
    try:
        device = device_service.initialize_device(db, payload.secret_key, payload.invite_code)
    except HTTPException as e:
        logger.warning(f"Init rejected for secret_key={payload.secret_key[:8]}...: {e.detail}")
        raise

    logger.info(f"Init ok device_id={device.id} ac_id={device.ac_id}")
    return schema.DeviceInitializationResponse(device_id=device.id, ac_id=device.ac_id, status=device.status)


@router.post("/link", response_model=schema.DeviceLinkResponse)
def link_device(
    payload: schema.DeviceLinkRequest,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(
        require_permission("ac_device", "write", resolve_building_id_from_device_link)
    ),
):
    try:
        device, ac = device_service.link_device_to_ac(db, payload)
    except HTTPException as e:
        logger.warning(f"User {current_user.id} failed to link device to ac_id={payload.ac_id}: {e.detail}")
        raise

    logger.info(f"User {current_user.id} linked device {device.id} to ac {ac.id}")
    return schema.DeviceLinkResponse(
        device_id=device.id,
        ac_id=ac.id,
        status=device.status,
        ac_setup_complete=ac.is_setup_complete,
    )

@router.post("/sensor-reading", response_model=schema.SensorReadingIngestResponse)
def submit_sensor_reading(payload: schema.SensorReadingCreate, db: Session = Depends(get_db)):
    try:
        reading = device_service.record_sensor_reading(db, payload)
    except HTTPException as e:
        logger.warning(f"Sensor reading rejected for secret_key={payload.secret_key[:8]}...: {e.detail}")
        raise

    logger.info(f"Sensor reading recorded device_id={reading.device_id} reading_id={reading.id}")
    return schema.SensorReadingIngestResponse(
        id=reading.id,
        device_id=reading.device_id,
        ac_id=reading.device.ac_id,  # requires SensorReading.device relationship — see note below
        timestamp=reading.timestamp,
    )