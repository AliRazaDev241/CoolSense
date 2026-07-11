"""Floor services - floor listing, creation, and removal"""
from typing import List
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from models import Floor
from schema import FloorCreate


def list_floors_by_building(building_id: int, db: Session) -> List[Floor]:
    """Return all floors belonging to a given building"""
    return db.query(Floor).filter(Floor.building_id == building_id).all()


def create_floor(floor_data: FloorCreate, db: Session) -> Floor:
    """Create a new floor in a building"""
    existing = (
        db.query(Floor)
        .filter(
            Floor.building_id == floor_data.building_id,
            Floor.floor_name == floor_data.floor_name,
        )
        .first()
    )
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="A floor with this name already exists in this building",
        )

    new_floor = Floor(
        building_id=floor_data.building_id,
        floor_name=floor_data.floor_name,
    )
    db.add(new_floor)
    db.commit()
    db.refresh(new_floor)
    return new_floor


def delete_floor(floor_id: int, db: Session) -> None:
    """Delete a floor (hard delete — cascades to ACs on this floor per FK ondelete=CASCADE)"""
    floor = db.query(Floor).filter(Floor.id == floor_id).first()
    if not floor:
        raise HTTPException(status_code=404, detail="Floor not found")
    db.delete(floor)
    db.commit()