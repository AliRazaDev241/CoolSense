"""API endpoints for authentication, building creation/joining, and invites"""

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from core.db import get_db
import schema
import models
from services import auth as auth_service
from core.logger import get_logger
from typing import Annotated, TypeAlias

logger = get_logger(__name__)
router = APIRouter(prefix="/auth", tags=["Auth"])
DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(auth_service.get_current_user)]


@router.post(
    "/register",
    response_model=schema.AuthResponse,
    responses={
        400: {"description": "Email already registered"},
        422: {"description": "Validation error"},
    },
)
def register(user: schema.UserRegister, db: DbSession):
    """Register a new user"""

    # Check if email already exists
    existing = auth_service.get_user_by_email(user.email, db)
    if existing:
        logger.warning("Registration attempt with existing email: %s", user.email)
        raise HTTPException(status_code=400, detail="Email already registered")

    # Create new user (returns SQLAlchemy model)
    new_user = auth_service.create_user(user, db)

    # Convert SQLAlchemy model to Pydantic schema
    user_response = schema.UserResponse.model_validate(new_user)

    # Generate JWT token
    token = auth_service.create_access_token(new_user)

    return schema.AuthResponse(
        token=schema.Token(access_token=token),
        user=user_response,
    )


@router.post(
    "/login",
    response_model=schema.AuthResponse,
    responses={
        401: {"description": "Invalid email or password"},
    },
)
def login(credentials: schema.UserLogin, db: DbSession):
    """Login an existing user"""

    # Authenticate user
    user = auth_service.authenticate_user(credentials.email, credentials.password, db)
    if not user:
        logger.warning("Failed login attempt for email: %s", credentials.email)
        raise HTTPException(status_code=401, detail="Invalid email or password")

    # Convert SQLAlchemy model to Pydantic schema
    user_response = schema.UserResponse.model_validate(user)

    token = auth_service.create_access_token(user)

    return schema.AuthResponse(
        token=schema.Token(access_token=token),
        user=user_response,
    )








@router.post(
    "/building",
    response_model=schema.BuildingResponse,
    responses={
        422: {"description": "Validation error"},
    },
)
def create_building(
    building_data: schema.BuildingCreate,
    current_user: CurrentUser,
    db: DbSession,
):
    """Create a new building. Also marks user onboardinf as complete"""

    new_building = auth_service.create_building(building_data, current_user, db)

    logger.info(
        "User %s created building %s (%s)",
        current_user.id,
        new_building.id,
        new_building.type,
    )

    return schema.BuildingResponse.model_validate(new_building)


@router.post(
    "/building/join",
    response_model=schema.MemberResponse,
    responses={
        400: {"description": "Invalid, expired, or fully used invite code"},
        422: {"description": "Validation error"},
    },
)
def join_building(
    invite_data: schema.InviteJoin,
    current_user: CurrentUser,
    db: DbSession,
):
    """
    Join a building using an invite code. also marks the user onboarding as complete"""

    member = auth_service.join_building_with_invite(
        invite_data.invite_code, current_user, db
    )

    if not member:
        logger.warning(
            "User %s failed to join building with invite code: %s",
            current_user.id,
            invite_data.invite_code,
        )
        raise HTTPException(
            status_code=400,
            detail="Invalid, expired, or fully used invite code",
        )

    logger.info(
        "User %s joined building %s via invite code",
        current_user.id,
        member.building_id,
    )

    return schema.MemberResponse.model_validate(member)


@router.post(
    "/invite",
    response_model=schema.InviteResponse,
    responses={
        403: {"description": "User is not a manager/owner of this building"},
        422: {"description": "Validation error"},
    },
)
def create_invite(
    invite_data: schema.InviteCreate,
    current_user: CurrentUser,
    db: DbSession,
):
    """Generate an invite for a building."""

    if not auth_service.user_manages_building(
        current_user.id, invite_data.building_id, db
    ):
        logger.warning(
            "User %s attempted to create invite for building %s without permission",
            current_user.id,
            invite_data.building_id,
        )
        raise HTTPException(
            status_code=403,
            detail="You do not have permission to create invites for this building",
        )

    new_invite = auth_service.create_invite(invite_data, current_user, db)

    logger.info(
        "User %s created a %s invite for building %s",
        current_user.id,
        new_invite.invite_type,
        new_invite.building_id,
    )

    return schema.InviteResponse.model_validate(new_invite)
