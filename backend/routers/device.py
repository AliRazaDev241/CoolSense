"""HTTP + WebSocket layer for device pairing/init/control. No DB queries
here beyond what the WS handshake needs to identify a device — see
services/device.py for everything else."""

import asyncio
from datetime import datetime, timezone

from fastapi import APIRouter, Depends, WebSocket, WebSocketDisconnect
from fastapi.exceptions import HTTPException
from sqlalchemy.orm import Session

from core.db import get_db
from core.logger import get_logger
from core.rbac import require_permission
from core.resource_resolver import resolve_building_id_from_device_link
from core.connection_manager import connection_manager, IDENTIFY_TIMEOUT_SECONDS
import models
import schema
from services import device as device_service

router = APIRouter(prefix="/device", tags=["Device"])
logger = get_logger("device")


@router.post("/initialize", response_model=schema.DeviceInitializationResponse)
def initialize_device(payload: schema.DeviceInitializationRequest, db: Session = Depends(get_db)):
    try:
        device, brand, ir_codes = device_service.initialize_device(
            db, payload.secret_key, payload.invite_code
        )
    except HTTPException as e:
        logger.warning(f"Init rejected for secret_key={payload.secret_key[:8]}...: {e.detail}")
        raise

    logger.info(
        f"Init ok device_id={device.id} ac_id={device.ac_id} "
        f"brand_id={brand.id if brand else None} codes_returned={len(ir_codes)}"
    )
    return schema.DeviceInitializationResponse(
        device_id=device.id,
        ac_id=device.ac_id,
        status=device.status,
        brand_id=brand.id if brand else None,
        brand_name=brand.brand_name if brand else None,
        ir_codes=[schema.DeviceIRCodeResponse.model_validate(c) for c in ir_codes],
    )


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
        reading, device = device_service.record_sensor_reading(db, payload)
    except HTTPException as e:
        logger.warning(f"Sensor reading rejected for secret_key={payload.secret_key[:8]}...: {e.detail}")
        raise

    logger.info(f"Sensor reading recorded device_id={reading.device_id} reading_id={reading.id}")
    return schema.SensorReadingIngestResponse(
        id=reading.id,
        device_id=reading.device_id,
        ac_id=device.ac_id,
        timestamp=reading.timestamp,
    )


@router.post("/report-state", response_model=schema.DeviceReportStateResponse)
def report_detected_command(payload: schema.DeviceReportStateRequest, db: Session = Depends(get_db)):
    try:
        ac_id = device_service.report_detected_command(db, payload)
    except HTTPException as e:
        logger.warning(f"Report-state rejected for secret_key={payload.secret_key[:8]}...: {e.detail}")
        raise

    changed_fields = list(payload.model_dump(exclude_unset=True, exclude={"secret_key"}).keys())
    logger.info(f"Remote command applied ac_id={ac_id} fields={changed_fields}")

    return schema.DeviceReportStateResponse(ac_id=ac_id, updated=True)


@router.websocket("/ws")
async def device_websocket(websocket: WebSocket, db: Session = Depends(get_db)):
    """ESP32 opens this connection right after its first /device/initialize
    call (pre-claim) and holds it open through pairing and past claiming —
    per the resolved design. NOTE: a device row must already exist (i.e.
    /device/initialize must have been called at least once) before this
    connection can identify successfully — the identify step below looks
    up an existing Device by secret_key, it doesn't create one."""
    await websocket.accept()

    try:
        identify_msg = await asyncio.wait_for(
            websocket.receive_json(), timeout=IDENTIFY_TIMEOUT_SECONDS
        )
    except (asyncio.TimeoutError, WebSocketDisconnect):
        await websocket.close(code=4001, reason="Identify timeout")
        return

    secret_key = identify_msg.get("secret_key")
    if identify_msg.get("type") != "identify" or not secret_key:
        await websocket.close(code=4002, reason="Expected identify message")
        return

    device = db.query(models.Device).filter(models.Device.secret_key == secret_key).first()
    if device is None:
        await websocket.close(code=4003, reason="Unknown device")
        return

    device.is_online = True
    device.last_seen_at = datetime.now(timezone.utc)
    try:
        db.commit()
    except Exception:
        db.rollback()

    await connection_manager.register(device.id, websocket)
    logger.info(f"Device {device.id} WebSocket connected")

    try:
        while True:
            message = await websocket.receive_json()
            request_id = message.get("request_id")
            if request_id:
                resolved = connection_manager.resolve_pending(request_id, message)
                if not resolved:
                    logger.warning(
                        f"Device {device.id} sent reply for unknown/expired request_id={request_id}"
                    )
            # else: no request_id — treat as a heartbeat/keepalive frame.
            # Nothing to correlate; the receive_json() call above already
            # counts as activity on the connection.
    except WebSocketDisconnect:
        pass
    finally:
        connection_manager.unregister(device.id, websocket)
        try:
            device.is_online = False
            db.commit()
        except Exception:
            db.rollback()
        logger.info(f"Device {device.id} WebSocket disconnected")