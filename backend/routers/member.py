"""API endpoints for member management (list/remove members of a building)"""

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias

import schema
import models
from core.db import get_db
from core.auth import get_current_user
from core.logger import get_logger
from services import member as member_service
from services.building import user_manages_building

logger = get_logger(__name__)
router = APIRouter(prefix="/building/{building_id}/members", tags=["Members"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]

@router.get(
    "",
    response_model=schema.BuildingMembersResponse,
    responses={403: {"description": "Not a member of this building"}},
)
def list_members(
    building_id: int,
    current_user: CurrentUser,
    db: DbSession,
    search: str | None = None,
):
    """List all active members of a building, grouped into manager + members. Optionally filter members by username."""
    member_service.require_member(building_id, current_user, db)

    manager_row, member_rows = member_service.get_grouped_members(building_id, db, search=search)
    manager_member, manager_user = manager_row

    return schema.BuildingMembersResponse(
        manager=schema.MemberListResponse(id=manager_member.id, username=manager_user.username),
        members=[
            schema.MemberListResponse(id=m.id, username=u.username)
            for m, u in member_rows
        ],
    )


@router.delete(
    "/{member_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses={
        403: {"description": "Only managers can remove members"},
        404: {"description": "Member not found"},
        400: {"description": "Cannot remove the building manager or member already removed"},
    },
)
def remove_member(building_id: int, member_id: int, current_user: CurrentUser, db: DbSession):
    """Remove (deactivate) a member. Manager only."""
    member_service.remove_member(building_id, member_id, current_user, db)
    logger.info(
        "User %s removed member %s from building %s",
        current_user.id, member_id, building_id,
    )