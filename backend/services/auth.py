"""Auth services - user lookup, registration, login"""
from typing import Optional
from sqlalchemy.orm import Session
#new added
import re
import secrets
from fastapi import HTTPException
from core.auth import get_password_hash, verify_password
from core.logger import get_logger
from models import User, Member, Role
from schema import UserRegister
# //newly added for email configuration
from services.email import send_email
logger = get_logger(__name__)


def get_user_by_email(email: str, db: Session) -> Optional[User]:
    """Get a user by email"""
    return db.query(User).filter(User.email == email).first()

def get_user_by_username(username: str, db: Session) -> Optional[User]:
    """Get a user by username"""
    return db.query(User).filter(User.username == username).first()

def create_user(user_data: UserRegister, db: Session) -> User:
    """Create a new user"""
    hashed_password = get_password_hash(user_data.password)
    new_user = User(
        username=user_data.username,
        email=user_data.email,
        password_hash=hashed_password,
        onboarding_completed=False
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    logger.info(f"User created: {new_user.email} (ID: {new_user.id})")
    return new_user


# def authenticate_user(email: str, password: str, db: Session) -> Optional[User]:
#     """Authenticate a user by email and password"""
#     user = get_user_by_email(email, db)
#     if not user:
#         return None
#     if not verify_password(password, user.password_hash):
#         return None
#     return user

def authenticate_user(email: str, password: str, db: Session) -> Optional[User]:

    user = get_user_by_email(email, db)

    print("========== LOGIN DEBUG ==========")
    print("EMAIL:", email)
    print("USER FOUND:", user is not None)

    if not user:
        return None

    print("HASH FROM DB:", user.password_hash)

    result = verify_password(password, user.password_hash)

    print("PASSWORD MATCH:", result)
    print("================================")

    if not result:
        return None

    return user

def get_active_building_id(user_id: int, db: Session) -> Optional[int]:
    """Get the building a user is currently an active member of (1 user : 1 building)."""
    member = (
        db.query(Member)
        .filter(Member.user_id == user_id, Member.is_active == True)
        .first()
    )
    return member.building_id if member else None

from core.rbac import ROLE_TIER

def resolve_user_context(user: User, db: Session) -> dict:
    """
    Resolve tier/role/building for any account type:
    - admin/technician: via User.global_role_id, no building
    - regular members: via active Member row
    """
    if user.global_role_id is not None:
        role = db.query(Role).filter(Role.id == user.global_role_id).first()
        tier = ROLE_TIER.get(role.role_name) if role else None
        return {
            "tier": tier.value if tier else None,
            "role_name": role.role_name if role else None,
            "building_id": None,
        }

    member = (
        db.query(Member)
        .filter(Member.user_id == user.id, Member.is_active == True)
        .first()
    )
    if not member:
        return {"tier": None, "role_name": None, "building_id": None}

    role = db.query(Role).filter(Role.id == member.role_id).first()
    tier = ROLE_TIER.get(role.role_name) if role else None
    return {
        "tier": tier.value if tier else None,
        "role_name": role.role_name if role else None,
        "building_id": member.building_id,
    }




def _generate_unique_username(base: str, db: Session) -> str:
    """Derive a username from an email local-part or display name, ensuring uniqueness."""
    base = re.sub(r"[^a-zA-Z0-9_]", "", base)[:40] or "user"
    candidate = base
    suffix = 0
    while get_user_by_username(candidate, db):
        suffix += 1
        candidate = f"{base}{suffix}"
    return candidate


def authenticate_or_create_google_user(decoded_token: dict, db: Session) -> User:
    """
    Resolve a Firebase-verified Google identity to a CoolSense User.
    Uses email as the join key (User.email is already unique — no schema change needed).

    - Existing account with this email + Firebase confirms email_verified
      -> return that user, log in as-is.
    - No existing account -> create one with a random, never-shared password hash.
      onboarding_completed stays False. No Member/Building/Role touched here.
    """
    email = decoded_token.get("email")
    email_verified = decoded_token.get("email_verified", False)
    display_name = decoded_token.get("name")

    if not email:
        raise ValueError("Google account has no email")

    existing = get_user_by_email(email, db)
    if existing:
        if not email_verified:
            raise PermissionError("Google email is not verified; cannot sign in to existing account")
        return existing

    base_username = display_name.replace(" ", "").lower() if display_name else email.split("@")[0]
    username = _generate_unique_username(base_username, db)
    unusable_password = secrets.token_urlsafe(32)

    new_user = User(
        username=username,
        email=email,
        password_hash=get_password_hash(unusable_password),
        onboarding_completed=False,
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    logger.info(f"Google user created: {new_user.email} (ID: {new_user.id})")
    return new_user

def update_username(user: User, new_username: str, db: Session) -> User:
    existing = get_user_by_username(new_username, db)
    if existing and existing.id != user.id:
        raise HTTPException(status_code=400, detail="Username already taken")
    user.username = new_username
    db.commit()
    db.refresh(user)
    return user


def update_password(user: User, current_password: str, new_password: str, db: Session) -> User:
    if not verify_password(current_password, user.password_hash):
        raise HTTPException(status_code=400, detail="Current password is incorrect")
    user.password_hash = get_password_hash(new_password)
    db.commit()
    db.refresh(user)
    return user