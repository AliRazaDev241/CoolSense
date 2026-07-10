"""AC services - device listing and lookups"""
from typing import List
from sqlalchemy.orm import Session
from models import AC


def list_ac_by_floor(floor_id: int, db: Session) -> List[AC]:
    """Return all ACs belonging to a given floor"""
    return db.query(AC).filter(AC.floor_id == floor_id).all()