"""Auth services - user lookup, registration, login"""
from typing import Optional
from sqlalchemy.orm import Session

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