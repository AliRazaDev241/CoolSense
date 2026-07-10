"""Invite services - creating invites for a building"""
import secrets
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from models import Building, Invite, User
from schema import InviteCreate
from services.roles import get_role_by_name
from core.logger import get_logger

logger = get_logger("invite")


def generate_invite_code() -> str:
    """Generate a random invite code"""
    return secrets.token_urlsafe(6)[:6].upper()


def create_invite(invite_data: InviteCreate, current_user: User, db: Session) -> Invite:
    """
    Create an invite for a building.
    Role is determined automatically based on building type"""
    building = db.query(Building).filter(Building.id == invite_data.building_id).first()
    if not building:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Building not found"
        )
    role_name = "familymember" if building.type == "home" else "employee"
    target_role = get_role_by_name(role_name, db)
    if not target_role:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Role '{role_name}' not found in database",
        )

    invite_code = generate_invite_code()
    while db.query(Invite).filter(Invite.invite_code == invite_code).first():
        invite_code = generate_invite_code()

    existing_invite = (
        db.query(Invite)
        .filter(Invite.building_id == invite_data.building_id, Invite.status == "pending")
        .first()
    )

    if existing_invite:
        existing_invite.invited_by = current_user.id
        existing_invite.role_id = target_role.id
        existing_invite.invite_code = invite_code
        existing_invite.invite_type = invite_data.invite_type
        existing_invite.email = invite_data.email
        existing_invite.max_uses = invite_data.max_uses
        existing_invite.use_count = 0
        existing_invite.expires_at = invite_data.expires_at
        existing_invite.used_by = []

        db.commit()
        db.refresh(existing_invite)

        logger.info(f"Invite updated: {invite_code} for building {invite_data.building_id}")
        return existing_invite
    
    new_invite = Invite(
        building_id=invite_data.building_id,
        invited_by=current_user.id,
        role_id=target_role.id,
        invite_code=invite_code,
        invite_type=invite_data.invite_type,
        email=invite_data.email,
        status="pending",
        max_uses=invite_data.max_uses,
        use_count=0,
        expires_at=invite_data.expires_at,
        used_by=[],
    )

    db.add(new_invite)
    db.commit()
    db.refresh(new_invite)

    logger.info(f"Invite created: {invite_code} for building {invite_data.building_id}")
    return new_invite

def get_active_invite(building_id: int, db: Session) -> Invite:
    """Get the current active (pending) invite for a building."""
    invite = (
        db.query(Invite)
        .filter(Invite.building_id == building_id, Invite.status == "pending")
        .first()
    )
    if not invite:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active invite found for this building",
        )
    return invite