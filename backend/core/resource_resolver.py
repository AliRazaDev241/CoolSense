"""Resolves a building_id from a resource's path param, for use in RBAC dependencies"""
from typing import Annotated, TypeAlias, List
from fastapi import Depends, HTTPException, Query, Request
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
    ac_ids: Annotated[List[int], Query(min_length=1)],
    db: Session = Depends(get_db),
) -> int:
    """Resolve building_id from ac_ids passed as a query parameter (GET endpoints)."""
    results = (
        db.query(models.AC.id, models.Floor.building_id)
        .join(models.Floor, models.AC.floor_id == models.Floor.id)
        .filter(models.AC.id.in_(ac_ids))
        .all()
    )
    if len(results) != len(ac_ids):
        raise HTTPException(status_code=404, detail="One or more AC ids not found")

    building_ids = {row.building_id for row in results}
    if len(building_ids) > 1:
        raise HTTPException(status_code=400, detail="AC ids span more than one building")
    return building_ids.pop()


def resolve_building_id_from_invite_create(invite_data: schema.InviteCreate) -> int:
    """Given an InviteCreate body, resolve building_id directly from the payload"""
    return invite_data.building_id

def resolve_building_id_from_floor_create(floor_data: schema.FloorCreate) -> int:
    """Given a FloorCreate body, resolve building_id directly from the payload"""
    return floor_data.building_id

def resolve_building_id_from_ac_create(ac_data: schema.ACCreate, db: DbSession) -> int:
    """Given an ACCreate body, resolve building_id via the floor_id in the payload"""
    floor = db.query(models.Floor).filter(models.Floor.id == ac_data.floor_id).first()
    if not floor:
        raise HTTPException(status_code=404, detail="Floor not found")
    return floor.building_id

def resolve_building_id_from_schedule_create(schedule_data: schema.ScheduleCreate, db: DbSession) -> int:
    """Given a ScheduleCreate body, resolve building_id and ensure all ac_ids belong to it"""
    rows = (
        db.query(models.AC.id, models.Floor.building_id)
        .join(models.Floor, models.AC.floor_id == models.Floor.id)
        .filter(models.AC.id.in_(schedule_data.ac_ids))
        .all()
    )
    found_ids = {row.id for row in rows}
    missing_ids = set(schedule_data.ac_ids) - found_ids
    if missing_ids:
        raise HTTPException(status_code=404, detail=f"AC id(s) {sorted(missing_ids)} not found")

    building_ids = {row.building_id for row in rows}
    if len(building_ids) > 1:
        raise HTTPException(status_code=400, detail="All ac_ids must belong to the same building")
    return building_ids.pop()

def resolve_building_id_from_schedule(schedule_id: int, db: DbSession) -> int:
    """Given a schedule_id path param, resolve building_id via its linked ACs"""
    result = (
        db.query(models.Floor.building_id)
        .join(models.AC, models.AC.floor_id == models.Floor.id)
        .join(models.ScheduledAC, models.ScheduledAC.ac_id == models.AC.id)
        .filter(models.ScheduledAC.schedule_id == schedule_id)
        .first()
    )
    if not result:
        raise HTTPException(status_code=404, detail="Schedule not found")
    return result.building_id


def resolve_building_id_from_query(request: Request) -> int:
    building_id = request.query_params.get("building_id")
    if building_id is None:
        raise HTTPException(422, "building_id query parameter is required")
    return int(building_id)


def resolve_building_id_from_device_link(link_data: schema.DeviceLinkRequest, db: DbSession) -> int:
    """Given a DeviceLinkRequest body, resolve building_id via the ac_id in the payload.
    Mirrors resolve_building_id_from_ac, but reads ac_id from the body instead of a path param."""
    result = (
        db.query(models.Floor.building_id)
        .join(models.AC, models.AC.floor_id == models.Floor.id)
        .filter(models.AC.id == link_data.ac_id)
        .first()
    )
    if not result:
        raise HTTPException(status_code=404, detail="AC not found")
    return result.building_id