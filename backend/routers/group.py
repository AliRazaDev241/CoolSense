"""API endpoints for creating and listing AC groups"""
from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias
from core.db import get_db
from core.rbac import require_permission
from core.resource_resolver import (
    resolve_building_id_from_path,
    resolve_building_id_from_group_create,
    resolve_building_id_from_group,
)
from core.logger import get_logger
import schema
import models
from services import group as groups_service

logger = get_logger(__name__)
router = APIRouter(prefix="/group", tags=["Group"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
RequireGroupWrite: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("groups", "write", resolve_building_id_from_group_create)),
]
RequireGroupRead: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("groups", "read", resolve_building_id_from_path)),
]
RequireGroupDelete: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("groups", "write", resolve_building_id_from_group)),
]


@router.post(
    "/create",
    response_model=schema.GroupResponse,
    responses={
        400: {"description": "Invalid AC id(s) for building, or duplicate group name"},
        422: {"description": "Validation error"},
    },
)
def create_group(
    group_data: schema.GroupCreate,
    current_user: RequireGroupWrite,
    db: DbSession,
):
    """Create a new group of ACs within a building"""
    try:
        new_group = groups_service.create_group(group_data, db)
    except HTTPException as e:
        logger.error(
            "User %s failed to create group in building %s: %s",
            current_user.id,
            group_data.building_id,
            e.detail,
        )
        raise
    logger.info(
        "User %s created group %s (%s) in building %s",
        current_user.id,
        new_group.id,
        new_group.group_name,
        group_data.building_id,
    )
    return schema.GroupResponse(
        id=new_group.id,
        group_name=new_group.group_name,
        ac_ids=group_data.ac_ids,
    )


@router.get(
    "/{building_id}",
    response_model=list[schema.GroupResponse],
)
def list_groups(
    building_id: int,
    current_user: RequireGroupRead,
    db: DbSession,
):
    """List all groups (with member AC ids) for a building, for filter selection"""
    groups = groups_service.list_groups_by_building(building_id, db)
    logger.info(
        "User %s listed %s groups for building %s",
        current_user.id,
        len(groups),
        building_id,
    )
    return [schema.GroupResponse(**g) for g in groups]

@router.delete(
    "/{group_id}",
    response_model=schema.GroupResponse,
    responses={
        404: {"description": "Group not found"},
    },
)
def delete_group(
    group_id: int,
    current_user: RequireGroupDelete,
    db: DbSession,
):
    """Delete a group by id"""
    ac_ids = [
        row.ac_id for row in db.query(models.GroupMember.ac_id)
        .filter(models.GroupMember.group_id == group_id)
        .all()
    ]
    deleted_group = groups_service.delete_group(group_id, db)
    logger.info(
        "User %s deleted group %s (%s)",
        current_user.id,
        deleted_group.id,
        deleted_group.group_name,
    )
    return schema.GroupResponse(
        id=deleted_group.id,
        group_name=deleted_group.group_name,
        ac_ids=ac_ids,
    )