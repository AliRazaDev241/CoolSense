"""API endpoints for member management (list/remove members of a building)"""

from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias

import schema
import models
from core.db import get_db
from core.rbac import require_permission
from core.resource_resolvers import resolve_building_id_from_path
from core.logger import get_logger
from services import member as member_service

logger = get_logger(__name__)
router = APIRouter(prefix="/building/{building_id}/members", tags=["Members"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]


@router.get(
    "",
    response_model=schema.BuildingMembersResponse,
    responses={403: {"description": "Not a member of this building"}},
)
def list_members(
    building_id: int,
    db: DbSession,
    search: str | None = None,
    current_user: models.User = Depends(
        require_permission("members", "read", resolve_building_id_from_path)
    ),
):
    """List all active members of a building, grouped into manager + members. Optionally filter members by username."""
    manager_row, member_rows = member_service.get_grouped_members(building_id, db, search=search)
    manager_member, manager_user = manager_row

    return schema.BuildingMembersResponse(
        manager=schema.MemberListResponse(id=manager_member.id, username=manager_user.username, email=manager_user.email),
        members=[
            schema.MemberListResponse(id=m.id, username=u.username, email=u.email)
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
def remove_member(
    building_id: int,
    member_id: int,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("members", "write", resolve_building_id_from_path)
    ),
):
    """Remove a member. Only Manager can do that."""
    member_service.remove_member(building_id, member_id, current_user, db)
    logger.info(
        "User %s removed member %s from building %s",
        current_user.id, member_id, building_id,
    )