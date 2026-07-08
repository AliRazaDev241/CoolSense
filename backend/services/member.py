"""Business logic for member management"""

from sqlalchemy.orm import Session
from models import Member, User, Role
from fastapi import HTTPException, status


def require_member(building_id: int, current_user: User, db: Session) -> Member:
    """Raises 403 if current_user is not an active member of this building"""
    member = (
        db.query(Member)
        .filter(
            Member.building_id == building_id,
            Member.user_id == current_user.id,
            Member.is_active == True,
        )
        .first()
    )
    if not member:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You are not a member of this building",
        )
    return member


def get_grouped_members(building_id: int, db: Session):
    """
    Get all active members of a building, split into:
    - manager: the single homeowner/officemanager
    - members: everyone else (familymember/employee)
    """
    manager_roles = ["homeowner", "officemanager"]

    rows = (
        db.query(Member, User, Role)
        .join(User, Member.user_id == User.id)
        .join(Role, Member.role_id == Role.id)
        .filter(Member.building_id == building_id, Member.is_active == True)
        .all()
    )

    manager_row = None
    member_rows = []

    for member, user, role in rows:
        if role.role_name in manager_roles:
            manager_row = (member, user)
        else:
            member_rows.append((member, user))

    if manager_row is None:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Building has no manager on record",
        )

    return manager_row, member_rows


def remove_member(building_id: int, member_id: int, db: Session) -> Member:
    """Soft-delete a member (set is_active = False). Blocks removing the manager."""
    member = (
        db.query(Member)
        .filter(Member.id == member_id, Member.building_id == building_id)
        .first()
    )
    if not member:
        raise HTTPException(status_code=404, detail="Member not found")

    role = db.query(Role).filter(Role.id == member.role_id).first()
    if role and role.role_name in ("homeowner", "officemanager"):
        raise HTTPException(status_code=400, detail="Cannot remove the building manager")

    member.is_active = False
    db.commit()
    db.refresh(member)
    return member