"""Admin-only services for managing technician accounts"""
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from typing import Optional
from models import User, Role
from schema import TechnicianCreate, TechnicianUpdate
from core.auth import get_password_hash

def _get_technician_role(db: Session) -> Role:
    role = db.query(Role).filter(Role.role_name == "technician").first()
    if not role:
        raise HTTPException(status_code=500, detail="Technician role not found in database")
    return role

def _get_technician(technician_id: int, db: Session) -> User:
    """Internal helper: fetch a technician by id, or raise 404"""
    role = _get_technician_role(db)
    user = (
        db.query(User)
        .filter(User.id == technician_id, User.global_role_id == role.id)
        .first()
    )
    if not user:
        raise HTTPException(status_code=404, detail="Technician not found")
    return user

def list_technicians(db: Session, search: Optional[str] = None) -> list[User]:
    """List all users with the technician global role. Optional search by username."""
    role = _get_technician_role(db)
    query = db.query(User).filter(User.global_role_id == role.id)
    if search:
        query = query.filter(User.username.ilike(f"%{search}%"))
    return query.all()

def create_technician(data: TechnicianCreate, db: Session) -> User:
    """Create a new technician account. No building membership is created."""
    role = _get_technician_role(db)
    if db.query(User).filter(User.email == data.email).first():
        raise HTTPException(status_code=400, detail="Email already registered")
    if db.query(User).filter(User.username == data.username).first():
        raise HTTPException(status_code=400, detail="Username already taken")

    new_user = User(
        username=data.username,
        email=data.email,
        password_hash=get_password_hash(data.password),
        onboarding_completed=True,  # technicians don't go through building onboarding
        global_role_id=role.id,
    )
    db.add(new_user)
    db.commit()
    db.refresh(new_user)
    return new_user
def update_technician(technician_id: int, data: TechnicianUpdate, db: Session) -> User:
    """Edit a technician's username/email/password"""
    technician = _get_technician(technician_id, db)

    update_fields = data.model_dump(exclude_unset=True, exclude={"confirm_password"})

    if "email" in update_fields:
        existing = db.query(User).filter(User.email == update_fields["email"], User.id != technician_id).first()
        if existing:
            raise HTTPException(status_code=400, detail="Email already registered")

    if "username" in update_fields:
        existing = db.query(User).filter(User.username == update_fields["username"], User.id != technician_id).first()
        if existing:
            raise HTTPException(status_code=400, detail="Username already taken")

    if "password" in update_fields:
        update_fields["password_hash"] = get_password_hash(update_fields.pop("password"))

    for field, value in update_fields.items():
        setattr(technician, field, value)

    db.commit()
    db.refresh(technician)
    return technician

def delete_technician(technician_id: int, db: Session) -> None:
    """Delete a technician account"""
    technician = _get_technician(technician_id, db)
    db.delete(technician)
    db.commit()