"""Floor services - floor listing and lookups"""
from typing import List
from sqlalchemy.orm import Session
from models import Floor


def list_floors_by_building(building_id: int, db: Session) -> List[Floor]:
    """Return all floors belonging to a given building"""
    return db.query(Floor).filter(Floor.building_id == building_id).all()