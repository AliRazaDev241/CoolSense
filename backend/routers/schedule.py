"""API endpoints for creating, listing, searching, editing, and removing AC schedules"""
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias, Optional
from core.db import get_db
from core.rbac import require_permission
from core.resource_resolver import (
    resolve_building_id_from_path,
    resolve_building_id_from_schedule_create,
    resolve_building_id_from_schedule,
)
from core.logger import get_logger
import schema
import models
from services import schedule as schedule_service

logger = get_logger(__name__)
router = APIRouter(prefix="/schedule", tags=["Schedule"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
RequireScheduleRead: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("schedules", "read", resolve_building_id_from_path)),
]
RequireScheduleWriteCreate: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("schedules", "write", resolve_building_id_from_schedule_create)),
]
RequireScheduleWriteByID: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("schedules", "write", resolve_building_id_from_schedule)),
]

def _to_response(result: dict) -> schema.ScheduleResponse:
    s = result["schedule"]
    return schema.ScheduleResponse(
        id=s.id,
        user_id=s.user_id,
        ac_ids=result["ac_ids"],
        schedule_name=s.schedule_name,
        days_of_week=s.days_of_week,
        start_time=s.start_time,
        end_time=s.end_time,
        is_power_on=s.is_power_on,
        temperature=float(s.temperature),
        fan_speed=s.fan_speed,
        mode=s.mode,
        eco_mode=s.eco_mode,
        is_active=s.is_active,
        created_at=s.created_at,
    )


@router.get("/{building_id}", response_model=list[schema.ScheduleResponse])
def list_schedules(
    building_id: int, current_user: RequireScheduleRead, db: DbSession, search: Optional[str] = None
):
    """List all schedules applying to any AC in this building. Optional search by name."""
    results = schedule_service.list_schedules_by_building(building_id, db, search=search)
    logger.info("User %s listed %s schedules for building %s", current_user.id, len(results), building_id)
    return [_to_response(r) for r in results]


@router.post(
    "",
    response_model=schema.ScheduleResponse,
    status_code=status.HTTP_201_CREATED,
    responses={
        400: {"description": "All ac_ids must belong to the same building"},
        403: {"description": "Insufficient permissions"},
        404: {"description": "One or more AC ids not found"},
        422: {"description": "Validation error"},
    },
)
def create_schedule(schedule_data: schema.ScheduleCreate, current_user: RequireScheduleWriteCreate, db: DbSession):
    """Create a schedule targeting one or more ACs. Manager only."""
    result = schedule_service.create_schedule(schedule_data, current_user, db)
    logger.info("User %s created schedule %s for ACs %s", current_user.id, result["schedule"].id, result["ac_ids"])
    return _to_response(result)

@router.patch(
    "/{schedule_id}",
    response_model=schema.ScheduleResponse,
    responses={
        400: {"description": "All ac_ids must belong to the same building"},
        403: {"description": "Insufficient permissions"},
        404: {"description": "Schedule or AC not found"},
        422: {"description": "Validation error"},
    },
)
def update_schedule(
    schedule_id: int, schedule_data: schema.ScheduleUpdate, current_user: RequireScheduleWriteByID, db: DbSession
):
    """Edit an existing schedule. Manager only."""
    result = schedule_service.update_schedule(schedule_id, schedule_data, db)
    logger.info("User %s updated schedule %s", current_user.id, schedule_id)
    return _to_response(result)

@router.delete(
    "/{schedule_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses={403: {"description": "Insufficient permissions"}, 404: {"description": "Schedule not found"}},
)
def delete_schedule(schedule_id: int, current_user: RequireScheduleWriteByID, db: DbSession):
    """Delete a schedule. Manager only."""
    schedule_service.delete_schedule(schedule_id, db)
    logger.info("User %s deleted schedule %s", current_user.id, schedule_id)