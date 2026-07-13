"""API endpoints for building creation and joining via invite"""

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias

from core.db import get_db
from core.auth import get_current_user
from core.rbac import require_membership, ROLE_TIER
from core.resource_resolver import resolve_building_id_from_path
from core.logger import get_logger
import schema
import models
from services import building as buildings_service
from services.roles import get_role_by_id

logger = get_logger(__name__)
router = APIRouter(prefix="/building", tags=["Building"])
DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]

MemberDep: TypeAlias = Annotated[
    models.Member, Depends(require_membership(resolve_building_id_from_path))
]

@router.get(
    "/{building_id}/my-role",
    response_model=schema.MyRoleResponse,
    responses={403: {"description": "Not a member of this building"}},
)
def get_my_role(
    building_id: int,
    member: MemberDep,
    db: DbSession,
):
    role = get_role_by_id(member.role_id, db)
    tier = ROLE_TIER.get(role.role_name) if role else None
    if tier is None:
        raise HTTPException(status_code=500, detail="Unknown role")

    logger.info(
        "User %s fetched their role for building %s: %s",
        member.user_id, building_id, tier.value,
    )
    return schema.MyRoleResponse(tier=tier.value, role_name=role.role_name)

@router.post(
    "/create",
    response_model=schema.BuildingResponse,
    responses={
        422: {"description": "Validation error"},
    },
)
def create_building(
    building_data: schema.BuildingCreate,
    current_user: CurrentUser,
    db: DbSession,
):
    """Create a new building. Also marks user onboarding as complete"""

    try:
        new_building = buildings_service.create_building(building_data, current_user, db)
    except HTTPException as e:
        logger.error(
            "User %s failed to create building: %s", current_user.id, e.detail
        )
        raise

    logger.info(
        "User %s created building %s (%s)",
        current_user.id,
        new_building.id,
        new_building.type,
    )

    return schema.BuildingResponse.model_validate(new_building)


@router.post(
    "/join",
    response_model=schema.MemberResponse,
    responses={
        400: {"description": "Invalid, expired, or fully used invite code"},
        422: {"description": "Validation error"},
    },
)
def join_building(
    invite_data: schema.InviteJoin,
    current_user: CurrentUser,
    db: DbSession,
):
    """Join a building using an invite code. it also marks the user onboarding as complete"""
    member = buildings_service.join_building_with_invite(
        invite_data.invite_code, current_user, db
    )

    if not member:
        logger.warning(
            "User %s failed to join building with invite code: %s",
            current_user.id,
            invite_data.invite_code,
        )
        raise HTTPException(
            status_code=400,
            detail="Invalid, expired, or fully used invite code",
        )

    logger.info(
        "User %s joined building %s via invite code",
        current_user.id,
        member.building_id,
    )

    return schema.MemberResponse.model_validate(member)


