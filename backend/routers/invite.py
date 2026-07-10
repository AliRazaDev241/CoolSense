"""API endpoints for creating invites"""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias

from core.db import get_db
from core.auth import get_current_user
from core.logger import get_logger
import schema
import models
from services import invite as invite_service
from services.building import user_manages_building

logger = get_logger(__name__)
router = APIRouter(prefix="/invite", tags=["Invite"])
DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]


@router.post(
    "",
    response_model=schema.InviteResponse,
    responses={
        403: {"description": "User is not a manager of this building"},
        422: {"description": "Validation error"},
    },
)
def create_invite(
    invite_data: schema.InviteCreate,
    current_user: CurrentUser,
    db: DbSession,
):
    """Generate an invite for a building. Only manager can do it"""
    if not user_manages_building(current_user.id, invite_data.building_id, db):
        logger.warning(
            "User %s attempted to create invite for building %s without permission",
            current_user.id,
            invite_data.building_id,
        )
        raise HTTPException(
            status_code=403,
            detail="You do not have permission to create invites for this building",
        )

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