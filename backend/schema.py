"""Pydantic schemas for API request and response validation"""

from typing import Literal, Optional, List
from datetime import datetime
from pydantic import BaseModel, ConfigDict, Field, EmailStr, field_validator
import re



class UserRegister(BaseModel):
    """Validates input on the Register screen before insertion into Users table"""

    username: str = Field(
        max_length=50,
        min_length=3,
        pattern=r"^[a-zA-Z0-9_]+$"
    )

    email: EmailStr = Field(max_length=100)

    password: str = Field(
        min_length=8,
        max_length=100
    )

    confirm_password: str =Field(
        min_length=8,
        max_length=100
    )

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v):
        """Validate password strength"""
        errors = []

        if len(v) < 8:
            errors.append("at least 8 characters")
        if not re.search(r"[A-Z]", v):
            errors.append("at least one uppercase letter")
        if not re.search(r"[a-z]", v):
            errors.append("at least one lowercase letter")
        if not re.search(r"\d", v):
            errors.append("at least one number")
        if not re.search(r"[!@#$%^&*(),.?\":{}|<>]", v):
            errors.append("at least one special character")

        if errors:
            raise ValueError(f"Password must contain: {', '.join(errors)}")
        return v

    @field_validator("confirm_password")
    @classmethod
    def passwords_match(cls, v, info):
        password = info.data.get("password")
        if password is not None and v != password:
            raise ValueError("passwords do not match")
        return v


class UserLogin(BaseModel):
    """Validates credentials submitted on the Login screen"""

    email: EmailStr
    password: str = Field(min_length=1)


class UserResponse(BaseModel):
    """Reads data from Users table"""

    id: int
    username: str
    email: str
    created_at: datetime
    onboarding_completed: bool

    model_config = ConfigDict(from_attributes=True)


class Token(BaseModel):
    """Returned on successful login/register"""

    access_token: str
    token_type: Literal["bearer"] = "bearer"


class AuthResponse(BaseModel):
    """Combined payload returned after login/register"""

    token: Token
    user: UserResponse


class BuildingCreate(BaseModel):
    """Validates input when a user creates a new building (becomes manager/owner)"""

    type: Literal["home", "office"]
    name: str = Field(min_length=1, max_length=100)
    address: str = Field(min_length=1)
    city: str = Field(min_length=1, max_length=50)
    country: str = Field(min_length=1, max_length=50)


class BuildingResponse(BaseModel):
    """Reads data from Building table"""
    
    id: int
    owner_user_id: int  
    type: Literal["home", "office"]
    name: str
    address: str
    city: str
    country: str
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class MemberResponse(BaseModel):
    """Reads data from Member table"""

    id: int
    building_id: int
    user_id: int
    role_id: int
    joined_at: datetime
    is_active: bool

    model_config = ConfigDict(from_attributes=True)


class InviteCreate(BaseModel):
    """
    Validates input when a manager/owner generates an invite for their building"""

    building_id: int
    invite_type: Literal["single_use", "reusable"]

    # Required only for single_use invites
    email: Optional[EmailStr] = None

    # Optional for reusable invites. NULL/omitted = unlimited.
    max_uses: Optional[int] = Field(default=None, gt=0)

    # Optional expiry. NULL/omitted = never expires.
    expires_at: Optional[datetime] = None

    @field_validator("email")
    @classmethod
    def email_required_for_single_use(cls, v, info):
        invite_type = info.data.get("invite_type")
        if invite_type == "single_use" and v is None:
            raise ValueError("email is required for single_use invites")
        return v

    @field_validator("max_uses")
    @classmethod
    def max_uses_only_for_reusable(cls, v, info):
        invite_type = info.data.get("invite_type")
        if invite_type == "single_use" and v is not None:
            raise ValueError("max_uses is not applicable to single_use invites")
        return v


class InviteJoin(BaseModel):
    """Validates input when a user attempts to join a building using an invite code"""

    invite_code: str = Field(min_length=1, max_length=20)


class InviteResponse(BaseModel):
    """Reads data from Invite table"""

    id: int
    building_id: int
    invited_by: int
    role_id: int
    invite_code: str
    invite_type: Literal["single_use", "reusable"]
    email: Optional[str] = None
    status: Literal["pending", "accepted", "expired", "cancelled"]
    max_uses: Optional[int] = None
    use_count: int
    created_at: datetime
    expires_at: Optional[datetime] = None
    used_by: List[int] = []

    model_config = ConfigDict(from_attributes=True)