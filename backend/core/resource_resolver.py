"""Resolves a building_id from a resource's path param, for use in RBAC dependencies"""
from typing import Annotated, TypeAlias, List
from fastapi import Depends, HTTPException, Query
from sqlalchemy.orm import Session
from core.db import get_db
import models
import schema

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]


def resolve_building_id_from_ac(ac_id: int, db: DbSession) -> int:
    """Given an ac_id path param, resolve the building_id it belongs to via floor"""
    result = (
        db.query(models.Floor.building_id)
        .join(models.AC, models.AC.floor_id == models.Floor.id)
        .filter(models.AC.id == ac_id)
        .first()
    )
    if not result:
        raise HTTPException(status_code=404, detail="AC not found")
    return result.building_id

def resolve_building_id_from_ac_settings_bulk(
    settings_data: schema.ACSettingsBulkUpdate, db: DbSession
) -> int:
    """Given a bulk settings update body, validate all ac_ids exist and belong
    to the same building, then return that building_id for the RBAC check."""
    if not settings_data.ac_ids:
        raise HTTPException(status_code=404, detail="No AC ids provided")

    rows = (
        db.query(models.AC.id, models.Floor.building_id)
        .join(models.Floor, models.AC.floor_id == models.Floor.id)
        .filter(models.AC.id.in_(settings_data.ac_ids))
        .all()
    )
    found_ids = {row.id for row in rows}
    missing_ids = set(settings_data.ac_ids) - found_ids
    if missing_ids:
        raise HTTPException(
            status_code=404, detail=f"AC id(s) {sorted(missing_ids)} not found"
        )
    building_ids = {row.building_id for row in rows}
    if len(building_ids) > 1:
        raise HTTPException(
            status_code=400,
            detail="All ac_ids in a single update must belong to the same building",
        )
    return building_ids.pop()

def resolve_building_id_from_floor(floor_id: int, db: DbSession) -> int:
    """Given a floor_id path param, resolve the building_id it belongs to"""
    floor = db.query(models.Floor).filter(models.Floor.id == floor_id).first()
    if not floor:
        raise HTTPException(status_code=404, detail="Floor not found")
    return floor.building_id


def resolve_building_id_from_path(building_id: int) -> int:
    """Identity resolver: building_id is already the path param, nothing to look up"""
    return building_id


def resolve_building_id_from_group_create(group_data: schema.GroupCreate) -> int:
    """Given a GroupCreate body, resolve building_id directly from the payload"""
    return group_data.building_id


def resolve_building_id_from_group(group_id: int, db: DbSession) -> int:
    """Given a group_id path param, resolve the building_id it belongs to"""
    group = db.query(models.Group).filter(models.Group.id == group_id).first()
    if not group:
        raise HTTPException(status_code=404, detail="Group not found")
    return group.building_id


def resolve_building_id_from_ac_ids_query(
    ac_ids: Annotated[List[int], Query(min_length=1)], db: DbSession
) -> int:
    """Given ac_ids as query params, validate all exist and belong to the
    same building, then return that building_id for the RBAC check."""
    rows = (
        db.query(models.AC.id, models.Floor.building_id)
        .join(models.Floor, models.AC.floor_id == models.Floor.id)
        .filter(models.AC.id.in_(ac_ids))
        .all()
    )
    found_ids = {row.id for row in rows}
    missing_ids = set(ac_ids) - found_ids
    if missing_ids:
        raise HTTPException(
            status_code=404, detail=f"AC id(s) {sorted(missing_ids)} not found"
        )
    building_ids = {row.building_id for row in rows}
    if len(building_ids) > 1:
        raise HTTPException(
            status_code=400,
            detail="All ac_ids in a single request must belong to the same building",
        )
    return building_ids.pop()


def resolve_building_id_from_invite_create(invite_data: schema.InviteCreate) -> int:
    """Given an InviteCreate body, resolve building_id directly from the payload"""
    return invite_data.building_id