"""API endpoints for creating, listing, and removing ACs"""
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias, Optional
from core.db import get_db
from core.rbac import require_permission
from core.resource_resolver import (
    resolve_building_id_from_floor,
    resolve_building_id_from_ac,
    resolve_building_id_from_ac_create,
)
from core.logger import get_logger
import schema
import models
from services import ac as ac_service

logger = get_logger(__name__)
router = APIRouter(prefix="/ac", tags=["AC"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
RequireACRead: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("ac_device", "read", resolve_building_id_from_floor)),
]
RequireACWriteCreate: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("ac_device", "write", resolve_building_id_from_ac_create)),
]
RequireACWriteDelete: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("ac_device", "write", resolve_building_id_from_ac)),
]
@router.post(
    "",
    response_model=schema.ACListResponse,
    status_code=status.HTTP_201_CREATED,
    responses={
        403: {"description": "Insufficient permissions"},
        404: {"description": "Floor not found"},
        422: {"description": "Validation error"},
    },
)
def create_ac(ac_data: schema.ACCreate, current_user: RequireACWriteCreate, db: DbSession):
    """Register a new AC on a floor. Manager (or technician) only."""
    new_ac = ac_service.create_ac(ac_data, current_user, db)
    logger.info("User %s registered AC %s on floor %s", current_user.id, new_ac.id, new_ac.floor_id)
    return schema.ACListResponse.model_validate(new_ac)


@router.delete(
    "/{ac_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses={
        403: {"description": "Insufficient permissions"},
        404: {"description": "AC not found"},
    },
)
def delete_ac(ac_id: int, current_user: RequireACWriteDelete, db: DbSession):
    """Delete an AC. Manager (or technician) only."""
    ac_service.delete_ac(ac_id, db)
    logger.info("User %s deleted AC %s", current_user.id, ac_id)

@router.get("/floor/{floor_id}", response_model=list[schema.ACListResponse])
def list_ac_by_floor(
    floor_id: int,
    current_user: RequireACRead,
    db: DbSession,
    search: Optional[str] = None,
):
    """List all ACs on a given floor. Optional search by device name."""
    acs = ac_service.list_ac_by_floor(floor_id, db, search=search)
    logger.info("User %s listed %s ACs for floor %s", current_user.id, len(acs), floor_id)
    return [schema.ACListResponse.model_validate(ac) for ac in acs]

@router.patch(
    "/{ac_id}",
    response_model=schema.ACListResponse,
    responses={
        400: {"description": "An AC with this name already exists on this floor"},
        403: {"description": "Insufficient permissions"},
        404: {"description": "AC not found"},
        422: {"description": "Validation error"},
    },
)
def update_ac(ac_id: int, ac_data: schema.ACUpdate, current_user: RequireACWriteDelete, db: DbSession):
    """Update an AC's device_name, brand, and/or model. Manager (or technician) only."""
    updated_ac = ac_service.update_ac(ac_id, ac_data, db)
    logger.info("User %s updated AC %s", current_user.id, ac_id)
    return schema.ACListResponse.model_validate(updated_ac)