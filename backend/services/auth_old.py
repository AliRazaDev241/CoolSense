"""Authentication services - registration, login, JWT, building management, invites"""

import os
import secrets
from pathlib import Path
from datetime import datetime, timedelta
from typing import Optional, Annotated
from jose import JWTError, jwt
from passlib.context import CryptContext
from sqlalchemy.orm import Session
from fastapi import HTTPException, status, Depends
from fastapi.security import OAuth2PasswordBearer
from dotenv import load_dotenv

from core.db import get_db
from core.logger import get_logger
from models import User, Building, Member, Invite, Role
from schema import UserRegister, UserLogin, BuildingCreate, InviteCreate

load_dotenv(dotenv_path=Path(__file__).parent.parent / ".env")

logger = get_logger(__name__)

pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/auth/login")


def get_password_hash(password: str) -> str:
    """Hash a password using bcrypt"""
    return pwd_context.hash(password)


def verify_password(plain_password: str, hashed_password: str) -> bool:
    """Verify a plain password against a hashed password"""
    return pwd_context.verify(plain_password, hashed_password)


SECRET_KEY = os.getenv("SECRET_KEY")
if not SECRET_KEY:
    raise RuntimeError("SECRET_KEY not set in environment variables!")

ALGORITHM = os.getenv("ALGORITHM", "HS256")
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", 30))


def create_access_token(user: User, expires_delta: Optional[timedelta] = None) -> str:
    """Create a JWT access token for a user"""
    data = {"sub": str(user.id), "email": user.email}
    to_encode = data.copy()
    expire = datetime.utcnow() + (
        expires_delta or timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, SECRET_KEY, algorithm=ALGORITHM)
    return encoded_jwt


def verify_token(token: str) -> Optional[dict]:
    """Verify a JWT token and return the payload"""
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        return payload
    except JWTError:
        return None


def get_user_by_email(email: str, db: Session) -> Optional[User]:
    """Get a user by email"""
    return db.query(User).filter(User.email == email).first()


def get_user_by_username(username: str, db: Session) -> Optional[User]:
    """Get a user by username"""
    return db.query(User).filter(User.username == username).first()


def get_user_by_id(user_id: int, db: Session) -> Optional[User]:
    """Get a user by ID"""
    return db.query(User).filter(User.id == user_id).first()


def create_user(user_data: UserRegister, db: Session) -> User:
    """Create a new user"""
    hashed_password = get_password_hash(user_data.password)
    new_user = User(
        username=user_data.username,
        email=user_data.email,
        password_hash=hashed_password,
        onboarding_completed=False,
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    logger.info(f"User created: {new_user.email} (ID: {new_user.id})")
    return new_user


def authenticate_user(email: str, password: str, db: Session) -> Optional[User]:
    """Authenticate a user by email and password"""
    user = get_user_by_email(email, db)
    if not user:
        return None
    if not verify_password(password, user.password_hash):
        return None
    return user


def get_current_user(
    token: Annotated[str, Depends(oauth2_scheme)],
    db: Annotated[Session, Depends(get_db)],
) -> User:
    """Get the current user from a JWT token"""
    payload = verify_token(token)
    if not payload:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired token",
            headers={"WWW-Authenticate": "Bearer"},
        )

    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token payload",
            headers={"WWW-Authenticate": "Bearer"},
        )

    user = get_user_by_id(int(user_id), db)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return user


def get_role_by_name(role_name: str, db: Session) -> Optional[Role]:
    """Get a role by name"""
    return db.query(Role).filter(Role.role_name == role_name).first()


def create_building(
    building_data: BuildingCreate, current_user: User, db: Session
) -> Building:
    """
    Create a new building for the current user.
    Assigns owner role based on building type.
    Marks user's onboarding as complete.
    """
    role_name = "home_owner" if building_data.type == "home" else "office_manager"
    owner_role = get_role_by_name(role_name, db)
    if not owner_role:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Role '{role_name}' not found in database",
        )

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

    logger.info(
        f"Building created: {new_building.name} (ID: {new_building.id}) by user {current_user.id}"
    )
    return new_building


def user_manages_building(user_id: int, building_id: int, db: Session) -> bool:
    """Check if a user is a manager/owner of a building"""

    manager_roles = ["home_owner", "office_manager"]

    member = (
        db.query(Member)
        .join(Role)
        .filter(
            Member.user_id == user_id,
            Member.building_id == building_id,
            Member.is_active == True,
            Role.role_name.in_(manager_roles),
        )
        .first()
    )

    return member is not None


def generate_invite_code() -> str:
    """Generate a random invite code"""
    return secrets.token_urlsafe(6)[:6].upper()


def create_invite(invite_data: InviteCreate, current_user: User, db: Session) -> Invite:
    """
    Create an invite for a building.
    Role is determined automatically based on building type.
    The invite code is always generated server-side (never supplied by the client).
    """

    building = db.query(Building).filter(Building.id == invite_data.building_id).first()
    if not building:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Building not found"
        )

    role_name = "family_member" if building.type == "home" else "employee"
    target_role = get_role_by_name(role_name, db)
    if not target_role:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Role '{role_name}' not found in database",
        )

    invite_code = generate_invite_code()

    while db.query(Invite).filter(Invite.invite_code == invite_code).first():
        invite_code = generate_invite_code()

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


def join_building_with_invite(
    invite_code: str, current_user: User, db: Session
) -> Optional[Member]:
    """
    Join a building using an invite code.
    Checks that the invite is valid, not expired, and not fully used.
    """

    invite = db.query(Invite).filter(Invite.invite_code == invite_code).first()
    if not invite:
        return None

    if invite.status != "pending":
        return None
    if invite.expires_at and invite.expires_at < datetime.utcnow():
        invite.status = "expired"
        db.commit()
        return None

    if invite.max_uses is not None and invite.use_count >= invite.max_uses:
        invite.status = "expired"
        db.commit()
        return None

    # Check if user already belongs to this building
    existing_member = (
        db.query(Member)
        .filter(
            Member.building_id == invite.building_id, Member.user_id == current_user.id
        )
        .first()
    )
    if existing_member:
        return existing_member  # Already a member

    # For single_use invites, check if email matches
    if invite.invite_type == "single_use":
        if invite.email != current_user.email:
            logger.warning(
                f"Email mismatch for single-use invite: {invite.email} vs {current_user.email}"
            )
            return None

    # Create member
    new_member = Member(
        building_id=invite.building_id,
        user_id=current_user.id,
        role_id=invite.role_id,
        is_active=True,
    )
    db.add(new_member)

    # Update invite usage.
    invite.use_count += 1
    invite.used_by = (invite.used_by or []) + [current_user.id]

    # If single_use or max_uses reached, mark as accepted
    if invite.invite_type == "single_use":
        invite.status = "accepted"
    elif invite.max_uses is not None and invite.use_count >= invite.max_uses:
        invite.status = "accepted"

    # Mark user's onboarding as complete
    current_user.onboarding_completed = True

    db.commit()
    db.refresh(new_member)

    logger.info(
        f"User {current_user.id} joined building {invite.building_id} via invite {invite_code}"
    )
    return new_member


def get_role_by_id(role_id: int, db: Session) -> Optional[Role]:
    """Get a role by ID"""
    return db.query(Role).filter(Role.id == role_id).first()
