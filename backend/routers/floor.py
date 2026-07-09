"""API endpoints for listing floors within a building"""
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias
from core.db import get_db
from core.auth import get_current_user
from core.rbac import require_permission
from core.resource_resolver import resolve_building_id_from_path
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


@router.get(
    "/{building_id}",
    response_model=list[schema.FloorResponse],
)
def list_floors(
    building_id: int,
    current_user: RequireFloorRead,
    db: DbSession,
):
    """List all floors in a building"""
    floors = floor_service.list_floors_by_building(building_id, db)
    logger.info(
        "User %s listed %s floors for building %s",
        current_user.id,
        len(floors),
        building_id,
    )
    return [schema.FloorResponse.model_validate(f) for f in floors]