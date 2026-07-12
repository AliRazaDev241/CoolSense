"""API endpoints for creating, listing, searching, and removing floors, plus floor metrics"""
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias, Optional
from core.db import get_db
from core.rbac import require_permission
from core.resource_resolver import (resolve_building_id_from_path,
    resolve_building_id_from_floor,resolve_building_id_from_floor_create,
)
from core.logger import get_logger
import schema
import models
from services import floor as floor_service

logger = get_logger(__name__)
router = APIRouter(prefix="/floor", tags=["Floor"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
RequireFloorRead: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("floor", "read", resolve_building_id_from_path)),
]
RequireFloorReadByFloor: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("floor", "read", resolve_building_id_from_floor)),
]
RequireFloorWriteCreate: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("floor", "write", resolve_building_id_from_floor_create)),
]
RequireFloorWriteDelete: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("floor", "write", resolve_building_id_from_floor)),
]


@router.get("/{building_id}", response_model=list[schema.FloorListResponse])
def list_floors(
    building_id: int,
    current_user: RequireFloorRead,
    db: DbSession,
    search: Optional[str] = None,
):
    """List all floors in a building, with AC count. Optional search by floor name."""
    floors = floor_service.list_floors_by_building(building_id, db, search=search)
    logger.info("User %s listed %s floors for building %s", current_user.id, len(floors), building_id)
    return floors


@router.get("/{floor_id}/metrics", response_model=schema.FloorMetricsResponse)
def floor_metrics(floor_id: int, current_user: RequireFloorReadByFloor, db: DbSession):
    """Get total/active/idle AC counts and average temperature for a floor"""
    metrics = floor_service.get_floor_metrics(floor_id, db)
    logger.info("User %s viewed metrics for floor %s", current_user.id, floor_id)
    return metrics


@router.post(
    "",
    response_model=schema.FloorResponse,
    status_code=status.HTTP_201_CREATED,
    responses={
        400: {"description": "A floor with this name already exists in this building"},
        403: {"description": "Insufficient permissions"},
        422: {"description": "Validation error"},
    },
)
def create_floor(floor_data: schema.FloorCreate, current_user: RequireFloorWriteCreate, db: DbSession):
    """Create a new floor in a building. Manager only."""
    new_floor = floor_service.create_floor(floor_data, db)
    logger.info("User %s created floor %s in building %s", current_user.id, new_floor.id, new_floor.building_id)
    return schema.FloorResponse.model_validate(new_floor)


@router.delete(
    "/{floor_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses={
        403: {"description": "Insufficient permissions"},
        404: {"description": "Floor not found"},
    },
)
def delete_floor(floor_id: int, current_user: RequireFloorWriteDelete, db: DbSession):
    """Delete a floor (and all ACs on it). Manager only."""
    floor_service.delete_floor(floor_id, db)
    logger.info("User %s deleted floor %s", current_user.id, floor_id)