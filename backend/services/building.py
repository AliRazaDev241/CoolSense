"""Building services - creation, membership, ownership checks"""
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from core.logger import get_logger
from models import Building, Member, User
from schema import BuildingCreate
from services.roles import get_role_by_name

logger = get_logger(__name__)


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
        logger.error(f"Role '{role_name}' not found in database")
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

    except Exception as e:
        db.rollback()
        logger.error(
            f"Failed to create building for user {current_user.id}: {e}"
        )
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail="Failed to create building",
        )

    logger.info(
        f"Building created: {new_building.name} (ID: {new_building.id}) by user {current_user.id}"
    )
    return new_building