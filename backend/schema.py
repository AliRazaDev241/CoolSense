"""Pydantic schemas for API request and response validation"""

from typing import Literal, Optional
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
    
    confirm_password: str = Field(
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

    model_config = ConfigDict(from_attributes=True)


class Token(BaseModel):
    """Returned on successful login/register"""

    access_token: str
    token_type: Literal["bearer"] = "bearer"


class AuthResponse(BaseModel):
    """Combined payload returned after login/register"""

    token: Token
    user: UserResponse
    has_building: bool = False