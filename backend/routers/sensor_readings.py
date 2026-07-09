"""API endpoints for fetching sensor readings for one or more ACs"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias, List
from core.db import get_db
from core.auth import get_current_user
from core.rbac import require_permission
from core.resource_resolver import resolve_building_id_from_ac_settings_bulk
from core.logger import get_logger
import schema
import models
from services import sensor_readings as sensor_readings_service

logger = get_logger(__name__)
router = APIRouter(prefix="/sensor_readings", tags=["SensorReadings"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]


@router.get(
    "",
    response_model=schema.SensorReadingAggregateResponse,
    responses={
        403: {"description": "Not a member of this building, or insufficient role"},
        404: {"description": "None of the selected ACs have reported a reading yet"},
        422: {"description": "ac_ids must contain at least one id"},
    },
)
def get_readings(
    ac_ids: Annotated[List[int], Query(min_length=1)],
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("sensor_readings", "read", resolve_building_id_from_ac_settings_bulk)
    ),
):
    """Fetch sensor readings for one or more ACs.
    Single ac_id returns that AC's real values. Multiple ac_ids return averaged/summed values —
    see SensorReadingAggregateResponse field comments for which fields average vs sum."""
    try:
        result = sensor_readings_service.get_sensor_readings_aggregate(ac_ids, db)
    except HTTPException as e:
        logger.error(
            "User %s failed to fetch sensor readings for ACs %s: %s",
            current_user.id,
            ac_ids,
            e.detail,
        )
        raise
    logger.info("User %s fetched sensor readings for ACs %s", current_user.id, ac_ids)
    return schema.SensorReadingAggregateResponse(**result)