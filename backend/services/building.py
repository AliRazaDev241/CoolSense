"""Building services - creation, membership, and ownership checks"""
import secrets
from datetime import datetime
from typing import Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from models import Building, Member, Invite, User, Role
from schema import BuildingCreate
from services.roles import get_role_by_name


def create_building(
    building_data: BuildingCreate, current_user: User, db: Session
) -> Building:
    """
    Create a new building for the current user.
    Assigns owner role based on building type.
    Marks user's onboarding as complete.
    """
    role_name = "homeowner" if building_data.type == "home" else "officemanager"
    owner_role = get_role_by_name(role_name, db)
    if not owner_role:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Role '{role_name}' not found in database",
        )

    try:
        new_building = Building(
            owner_user_id=current_user.id,
            type=building_data.type,
            name=building_data.name,
            address=building_data.address,
            city=building_data.city,
            country=building_data.country,
        )
        db.add(new_building)
        db.flush()

        new_member = Member(
            building_id=new_building.id,
            user_id=current_user.id,
            role_id=owner_role.id,
            is_active=True,
        )
        db.add(new_member)

        current_user.onboarding_completed = True

        db.commit()
        db.refresh(new_building)

    except Exception:
        db.rollback()
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to create building",
        )

    return new_building


def user_manages_building(user_id: int, building_id: int, db: Session) -> bool:
    """Check if a user is a manager/owner of a building"""
    manager_roles = ["homeowner", "officemanager"]

    member = (
        db.query(Member)
        .join(Role, Member.role_id == Role.id)
        .filter(
            Member.user_id == user_id,
            Member.building_id == building_id,
            Member.is_active == True,
            Role.role_name.in_(manager_roles),
        )
        .first()
    )
    return member is not None


def join_building_with_invite(
    invite_code: str, current_user: User, db: Session
) -> Optional[Member]:
    """
    Join a building using an invite code.
    Checks that the invite is valid, not expired, and not fully used.
    """
    invite = (
        db.query(Invite)
        .filter(Invite.invite_code == invite_code.upper())
        .first()
    )
    if not invite:
        return None

    if invite.status != "pending":
        return None
    if invite.expires_at and invite.expires_at < datetime.utcnow():
        invite.status = "expired"
        db.commit()
        return None

    if invite.max_uses is not None and invite.use_count >= invite.max_uses:
        invite.status = "expired"
        db.commit()
        return None

    existing_member = (
        db.query(Member)
        .filter(
            Member.building_id == invite.building_id, Member.user_id == current_user.id
        )
        .first()
    )
    if existing_member:
        if not existing_member.is_active:
            existing_member.is_active = True
            db.commit()
            db.refresh(existing_member)
        return existing_member

    if invite.invite_type == "single_use":
        if invite.email != current_user.email:
            return None

    new_member = Member(
        building_id=invite.building_id,
        user_id=current_user.id,
        role_id=invite.role_id,
        is_active=True,
    )
    db.add(new_member)

    invite.use_count += 1
    invite.used_by = (invite.used_by or []) + [current_user.id]

    if invite.invite_type == "single_use":
        invite.status = "accepted"
    elif invite.max_uses is not None and invite.use_count >= invite.max_uses:
        invite.status = "accepted"

    current_user.onboarding_completed = True

    db.commit()
    db.refresh(new_member)

    return new_member