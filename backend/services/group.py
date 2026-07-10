"""Group services - creation and listing of AC groups"""
from typing import List
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from sqlalchemy.exc import IntegrityError
from models import Group, GroupMember, AC, Floor
from schema import GroupCreate


def create_group(group_data: GroupCreate, db: Session) -> Group:
    """
    Create a new group for a building with the given set of ACs.
    Validates every ac_id belongs to the specified building before inserting.
    """
    valid_ac_ids = {
        row.id
        for row in db.query(AC.id)
        .join(Floor, AC.floor_id == Floor.id)
        .filter(
            Floor.building_id == group_data.building_id,
            AC.id.in_(group_data.ac_ids),
        )
        .all()
    }
    invalid_ac_ids = set(group_data.ac_ids) - valid_ac_ids
    if invalid_ac_ids:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"AC id(s) {sorted(invalid_ac_ids)} do not belong to building {group_data.building_id}",
        )
    try:
        new_group = Group(
            building_id=group_data.building_id,
            group_name=group_data.group_name,
        )
        db.add(new_group)
        db.flush()
        for ac_id in group_data.ac_ids:
            db.add(GroupMember(group_id=new_group.id, ac_id=ac_id))
        db.commit()
        db.refresh(new_group)
    except IntegrityError:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="A group with this name already exists in this building",
        )
    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to create group",
        )
    return new_group


def list_groups_by_building(building_id: int, db: Session) -> List[dict]:
    """
    Return groups for a building as {id, group_name, ac_ids} dicts, for filter selection.
    Uses a single outer-joined query instead of one query per group (avoids N+1).
    """
    rows = (
        db.query(Group.id, Group.group_name, GroupMember.ac_id)
        .outerjoin(GroupMember, GroupMember.group_id == Group.id)
        .filter(Group.building_id == building_id)
        .all()
    )
    groups: dict[int, dict] = {}
    for group_id, group_name, ac_id in rows:
        entry = groups.setdefault(
            group_id, {"id": group_id, "group_name": group_name, "ac_ids": []}
        )
        if ac_id is not None:
            entry["ac_ids"].append(ac_id)
    return list(groups.values())


def delete_group(group_id: int, db: Session) -> Group:
    """Delete a group by id. GroupMembers cascade-delete via the FK's ondelete=CASCADE."""
    group = db.query(Group).filter(Group.id == group_id).first()
    if not group:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail=f"Group {group_id} not found",
        )
    db.delete(group)
    db.commit()
    return group