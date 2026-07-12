"""AC services - device listing, creation, and removal"""
from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from models import AC, User
from schema import ACCreate


def list_ac_by_floor(floor_id: int, db: Session) -> List[AC]:
    """Return all ACs belonging to a given floor"""
    return db.query(AC).filter(AC.floor_id == floor_id).all()


def create_ac(ac_data: ACCreate, current_user: User, db: Session) -> AC:
    """Register a new AC on a floor"""
    new_ac = AC(
        owner_user_id=current_user.id,
        floor_id=ac_data.floor_id,
        device_name=ac_data.device_name,
        brand=ac_data.brand,
        model=ac_data.model,
        is_setup_complete=False,
    )
    db.add(new_ac)
    db.commit()
    db.refresh(new_ac)
    return new_ac

def list_ac_by_floor(floor_id: int, db: Session, search: Optional[str] = None) -> List[AC]:
    """Return all ACs belonging to a given floor. Optional search by device_name."""
    query = db.query(AC).filter(AC.floor_id == floor_id)
    if search:
        query = query.filter(AC.device_name.ilike(f"%{search}%"))
    return query.all()
def delete_ac(ac_id: int, db: Session) -> None:
    """Delete an AC"""
    ac = db.query(AC).filter(AC.id == ac_id).first()
    if not ac:
        raise HTTPException(status_code=404, detail="AC not found")
    db.delete(ac)
    db.commit()