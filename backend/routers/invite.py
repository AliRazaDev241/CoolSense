"""API endpoints for creating invites"""
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias

from core.db import get_db
from core.rbac import require_permission
from core.resource_resolver import resolve_building_id_from_invite_create, resolve_building_id_from_path
from core.logger import get_logger
import schema
import models
from services import invite as invite_service

logger = get_logger(__name__)
router = APIRouter(prefix="/invite", tags=["Invite"])
DbSession: TypeAlias = Annotated[Session, Depends(get_db)]

RequireInviteRead: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("invite", "read", resolve_building_id_from_path)),
]

@router.post(
    "",
    response_model=schema.InviteResponse,
    responses={
        403: {"description": "Not a manager of this building"},
        404: {"description": "Building not found"},
        422: {"description": "Validation error"},
    },
)
def create_invite(
    invite_data: schema.InviteCreate,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("invite", "write", resolve_building_id_from_invite_create)
    ),
):
    """Generate an invite for a building. Only manager can do it"""
    new_invite = invite_service.create_invite(invite_data, current_user, db)

    logger.info(
        "User %s created a %s invite for building %s",
        current_user.id,
        new_invite.invite_type,
        new_invite.building_id,
    )

    return schema.InviteResponse.model_validate(new_invite)

@router.get(
    "",
    response_model=schema.InviteResponse,
    responses={
        403: {"description": "User is not a manager of this building"},
        404: {"description": "No active invite found for this building"},
        422: {"description": "Validation error"},
    },
)
def view_active_invite(
    building_id: int,
    current_user: RequireInviteRead,
    db: DbSession,
):
    """View the current active invite for a building (manager only)."""
    invite = invite_service.get_active_invite(building_id, db)
    return schema.InviteResponse.model_validate(invite)