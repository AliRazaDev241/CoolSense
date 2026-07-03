"""Pydantic schemas for API request and response validation"""

from typing import Literal, Optional
from datetime import datetime
from pydantic import BaseModel, ConfigDict, Field, field_validator

class UserRegister(BaseModel):
    """Validates input on the Register screen before insertion into Users table"""

    username: str = Field(max_length=50)
    email: str = Field(max_length=100)
    password: str = Field(min_length=8)
    confirm_password: str = Field(min_length=8)

    @field_validator("confirm_password")
    @classmethod
    def passwords_match(cls, v, info):
        password = info.data.get("password")
        if password is not None and v != password:
            raise ValueError("passwords do not match")
        return v


class UserLogin(BaseModel):
    """Validates credentials submitted on the Login screen"""

    email: str
    password: str


class UserResponse(BaseModel):
    """Formats user data when returning it to the client"""

    id: int
    username: str
    email: str
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)


class Token(BaseModel):
    """Returned on successful login/register so the client can authenticate future requests"""

    access_token: str
    token_type: Literal["bearer"] = "bearer"


class AuthResponse(BaseModel):
    """Combines everything the client needs after authentication"""

    token: Token
    user: UserResponse
    has_building: bool = False  # Default to False