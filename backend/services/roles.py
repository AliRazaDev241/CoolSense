# services/roles.py
from typing import Optional
from sqlalchemy.orm import Session
from models import Role


def get_role_by_name(role_name: str, db: Session) -> Optional[Role]:
    """Get a role by name"""
    return db.query(Role).filter(Role.role_name == role_name).first()


def get_role_by_id(role_id: int, db: Session) -> Optional[Role]:
    """Get a role by ID"""
    return db.query(Role).filter(Role.id == role_id).first()