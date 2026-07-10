"""Business logic for member management"""

from sqlalchemy.orm import Session
from fastapi import HTTPException, status

from models import Member, User, Role
from services.building import user_manages_building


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


def get_grouped_members(building_id: int, db: Session, search: str | None = None):
    MANAGER_ROLES = ("homeowner", "officemanager")
    query = (
        db.query(Member, User, Role)
        .join(User, Member.user_id == User.id)
        .join(Role, Member.role_id == Role.id)
        .filter(Member.building_id == building_id, Member.is_active == True)
    )

    rows = query.all()

    manager_row = None
    member_rows = []

    for member, user, role in rows:
        if role.role_name in MANAGER_ROLES:
            manager_row = (member, user)
        else:
            member_rows.append((member, user))

    if manager_row is None:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Building has no manager on record",
        )

    if search:
        search_lower = search.lower()
        member_rows = [
            (m, u) for m, u in member_rows if search_lower in u.username.lower()
        ]

    return manager_row, member_rows



def get_member_by_id(member_id: int, building_id: int, db: Session) -> Member:
    """Get a specific member by ID (including inactive ones)"""
    member = (
        db.query(Member)
        .filter(Member.id == member_id, Member.building_id == building_id)
        .first()
    )
    if not member:
        raise HTTPException(status_code=404, detail="Member not found")
    return member


def remove_member(
    building_id: int, member_id: int, current_user: User, db: Session
) -> Member:
    """
    Soft-delete a member (set is_active = False).
    Only managers can remove members. Cannot remove the manager or an already-inactive member.
    Resets onboarding_completed if the removed user has no other active memberships.
    """
    if not user_manages_building(current_user.id, building_id, db):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only managers can remove members",
        )

    member_to_remove = get_member_by_id(member_id, building_id, db)

    if not member_to_remove.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Member is already removed from this building",
        )

    role = db.query(Role).filter(Role.id == member_to_remove.role_id).first()
    if role and role.role_name in ("homeowner", "officemanager"):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot remove the building manager. Assign another manager first.",
        )

    user = db.query(User).filter(User.id == member_to_remove.user_id).first()
    if user:
        other_memberships = (
    db.query(Member)
    .filter(
        Member.user_id == user.id,
        Member.is_active == True,
        Member.id != member_to_remove.id,
    )
    .first()
)
if not other_memberships:
    user.onboarding_completed = False

    member_to_remove.is_active = False
    db.commit()
    db.refresh(member_to_remove)

    return member_to_remove



"""Business logic for member management"""

from sqlalchemy.orm import Session
from fastapi import HTTPException, status

from models import Member, User, Role
from services.building import user_manages_building
from core.logger import get_logger

logger = get_logger("member")

MANAGER_ROLES = ("homeowner", "officemanager")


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


def get_grouped_members(building_id: int, db: Session, search: str | None = None):
    """Get all active members of a building, split into manager + members. Optional search filters members by username."""
    query = (
        db.query(Member, User, Role)
        .join(User, Member.user_id == User.id)
        .join(Role, Member.role_id == Role.id)
        .filter(Member.building_id == building_id, Member.is_active == True)
    )

    rows = query.all()

    manager_row = None
    member_rows = []

    for member, user, role in rows:
        if role.role_name in MANAGER_ROLES:
            manager_row = (member, user)
        else:
            member_rows.append((member, user))

    if manager_row is None:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Building has no manager on record",
        )

    if search:
        search_lower = search.lower()
        member_rows = [
            (m, u) for m, u in member_rows if search_lower in u.username.lower()
        ]

    return manager_row, member_rows


def get_member_by_id(member_id: int, building_id: int, db: Session) -> Member:
    """Get a specific member by ID (including inactive ones)"""
    member = (
        db.query(Member)
        .filter(Member.id == member_id, Member.building_id == building_id)
        .first()
    )
    if not member:
        raise HTTPException(status_code=404, detail="Member not found")
    return member


def remove_member(
    building_id: int, member_id: int, current_user: User, db: Session
) -> Member:
    """
    Soft-delete a member
    Only managers can remove members.Resets onboarding_completed if the removed user has no other active memberships"""
    if not user_manages_building(current_user.id, building_id, db):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Only managers can remove members",
        )

    member_to_remove = get_member_by_id(member_id, building_id, db)

    if not member_to_remove.is_active:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Member is already removed from this building",
        )

    role = db.query(Role).filter(Role.id == member_to_remove.role_id).first()
    if role and role.role_name in MANAGER_ROLES:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Cannot remove the building manager. Assign another manager first.",
        )

    user = db.query(User).filter(User.id == member_to_remove.user_id).first()
    if user:
        other_memberships = (
            db.query(Member)
            .filter(
                Member.user_id == user.id,
                Member.is_active == True,
                Member.id != member_to_remove.id,
            )
            .first()
        )
        if not other_memberships:
            user.onboarding_completed = False
            logger.info(f"Reset onboarding_completed for user {user.id}")

    member_to_remove.is_active = False
    db.commit()
    db.refresh(member_to_remove)

    return member_to_remove