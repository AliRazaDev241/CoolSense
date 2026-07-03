"""API endpoints for authentication (login & register)"""

from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from db import get_db
import schema
from services import auth as auth_service
from logger import get_logger
from typing import Annotated, TypeAlias

logger = get_logger(__name__)
router = APIRouter(prefix="/auth", tags=["Auth"])
DbSession: TypeAlias = Annotated[Session, Depends(get_db)]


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
    
    # Check if user has a building
    has_building = auth_service.user_has_building(new_user.id, db)

    # Return response
    return schema.AuthResponse(
        token=schema.Token(access_token=token),
        user=user_response,  # ← Now it's a Pydantic schema
        has_building=has_building,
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
    
    # Generate JWT token
    token = auth_service.create_access_token(user)
    
    # Check if user has a building
    has_building = auth_service.user_has_building(user.id, db)

    # Return response
    return schema.AuthResponse(
        token=schema.Token(access_token=token),
        user=user_response,  # ← Now it's a Pydantic schema
        has_building=has_building,
    )