"""Floor services - floor listing, creation, removal, search and metrics"""
from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy import func
from sqlalchemy.orm import Session
from models import Floor, AC, ACSettings
from schema import FloorCreate

def list_floors_by_building(building_id: int, db: Session, search: Optional[str] = None) -> List[dict]:
    """Return all floors in a building, each with its AC count. Optional search by floor_name."""
    query = (
        db.query(
            Floor.id,
            Floor.floor_name,
            Floor.building_id,
            func.count(AC.id).label("total_acs"),
        )
        .outerjoin(AC, AC.floor_id == Floor.id)
        .filter(Floor.building_id == building_id)
        .group_by(Floor.id)
    )

    if search:
        query = query.filter(Floor.floor_name.ilike(f"%{search}%"))

    return query.all()


def get_floor_metrics(floor_id: int, db: Session) -> dict:
    """Return total,active,idle AC counts and average temperature for a floor"""
    floor = db.query(Floor).filter(Floor.id == floor_id).first()
    if not floor:
        raise HTTPException(status_code=404, detail="Floor not found")
    total_acs = db.query(AC).filter(AC.floor_id == floor_id).count()

    active_acs = (
        db.query(AC)
        .join(ACSettings, ACSettings.ac_id == AC.id)
        .filter(AC.floor_id == floor_id, ACSettings.is_power_on == True)
        .count()
    )

    idle_acs = total_acs - active_acs

    avg_temp = (
        db.query(func.avg(ACSettings.temperature))
        .join(AC, AC.id == ACSettings.ac_id)
        .filter(AC.floor_id == floor_id)
        .scalar()
    )

    return {
        "total_acs": total_acs,
        "active_acs": active_acs,
        "idle_acs": idle_acs,
        "avg_temperature": float(avg_temp) if avg_temp is not None else None,
    }


def create_floor(floor_data: FloorCreate, db: Session) -> Floor:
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
    """Delete a floor (cascades to ACs on this floor per FK ondelete=CASCADE)"""
    floor = db.query(Floor).filter(Floor.id == floor_id).first()
    if not floor:
        raise HTTPException(status_code=404, detail="Floor not found")
    db.delete(floor)
    db.commit()