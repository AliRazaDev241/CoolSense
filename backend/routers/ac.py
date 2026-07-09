"""API endpoints for listing ACs by floor"""
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias
from core.db import get_db
from core.auth import get_current_user
from core.rbac import require_permission
from core.resource_resolver import resolve_building_id_from_floor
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


@router.get(
    "/floor/{floor_id}",
    response_model=list[schema.ACListResponse],
)
def list_ac_by_floor(
    floor_id: int,
    current_user: RequireACRead,
    db: DbSession,
):
    """List all ACs on a given floor"""
    acs = ac_service.list_ac_by_floor(floor_id, db)
    logger.info(
        "User %s listed %s ACs for floor %s",
        current_user.id,
        len(acs),
        floor_id,
    )
    return [schema.ACListResponse.model_validate(ac) for ac in acs]