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

@router.get("/{building_id}", response_model=list[schema.ScheduleResponse])
def list_schedules(
    building_id: int,
    current_user: RequireScheduleRead,
    db: DbSession,
    search: Optional[str] = None,
):
    """List all schedules in a building."""
    schedules = schedule_service.list_schedules_by_building(building_id, db, search=search)
    logger.info("User %s listed %s schedules for building %s", current_user.id, len(schedules), building_id)
    return [schema.ScheduleResponse.model_validate(s) for s in schedules]


@router.post(
    "",
    response_model=schema.ScheduleResponse,
    status_code=status.HTTP_201_CREATED,
    responses={
        403: {"description": "Insufficient permissions"},
        404: {"description": "AC or Group not found"},
        422: {"description": "Validation error"},
    },
)
def create_schedule(
    schedule_data: schema.ScheduleCreate, current_user: RequireScheduleWriteCreate, db: DbSession
):
    """Create a schedule for a single AC or a group. Manager only."""
    new_schedule = schedule_service.create_schedule(schedule_data, current_user, db)
    logger.info("User %s created schedule %s", current_user.id, new_schedule.id)
    return schema.ScheduleResponse.model_validate(new_schedule)


@router.patch(
    "/{schedule_id}",
    response_model=schema.ScheduleResponse,
    responses={
        403: {"description": "Insufficient permissions"},
        404: {"description": "Schedule not found"},
        422: {"description": "Validation error"},
    },
)
def update_schedule(
    schedule_id: int, schedule_data: schema.ScheduleUpdate, current_user: RequireScheduleWriteByID, db: DbSession
):
    """Edit an existing schedule. Manager only."""
    updated = schedule_service.update_schedule(schedule_id, schedule_data, db)
    logger.info("User %s updated schedule %s", current_user.id, schedule_id)
    return schema.ScheduleResponse.model_validate(updated)


@router.delete(
    "/{schedule_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses={403: {"description": "Insufficient permissions"}, 404: {"description": "Schedule not found"}},
)
def delete_schedule(schedule_id: int, current_user: RequireScheduleWriteByID, db: DbSession):
    """Delete a schedule. Manager only."""
    schedule_service.delete_schedule(schedule_id, db)
    logger.info("User %s deleted schedule %s", current_user.id, schedule_id)