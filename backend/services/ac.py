"""AC services - device listing, creation, and removal"""
from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from models import AC, ACSettings, User
from schema import ACCreate, ACUpdate

def create_ac(ac_data: ACCreate, current_user: User, db: Session) -> AC:
    """Register a new AC on a floor"""
    existing = (
        db.query(AC)
        .filter(AC.floor_id == ac_data.floor_id, AC.device_name == ac_data.device_name)
        .first()
    )
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="An AC with this name already exists on this floor",
        )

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
    """Return all ACs belonging to a given floor, with live status from
    ac_settings where it exists. Optional search by device_name.

    AC has no is_power_on/temperature columns of its own — those live on
    ACSettings, and a brand-new/never-configured AC has no row there yet
    (outerjoin so it still shows up, just with null status)."""
    query = (
        db.query(AC, ACSettings.is_power_on, ACSettings.temperature)
        .outerjoin(ACSettings, ACSettings.ac_id == AC.id)
        .filter(AC.floor_id == floor_id)
    )
    if search:
        query = query.filter(AC.device_name.ilike(f"%{search}%"))

    results = []
    for ac, is_power_on, temperature in query.all():
        ac.is_power_on = is_power_on
        ac.temperature = float(temperature) if temperature is not None else None
        results.append(ac)
    return results


def delete_ac(ac_id: int, db: Session) -> None:
    """Delete an AC"""
    ac = db.query(AC).filter(AC.id == ac_id).first()
    if not ac:
        raise HTTPException(status_code=404, detail="AC not found")
    db.delete(ac)
    db.commit()

def update_ac(ac_id: int, ac_data: ACUpdate, db: Session) -> AC:
    """Update an AC's device_name, brand, and/or model"""
    ac = db.query(AC).filter(AC.id == ac_id).first()
    if not ac:
        raise HTTPException(status_code=404, detail="AC not found")

    update_fields = ac_data.model_dump(exclude_unset=True)

    if "device_name" in update_fields:
        duplicate = (
            db.query(AC)
            .filter(
                AC.floor_id == ac.floor_id,
                AC.device_name == update_fields["device_name"],
                AC.id != ac_id,
            )
            .first()
        )
        if duplicate:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="An AC with this name already exists on this floor",
            )

    for field, value in update_fields.items():
        setattr(ac, field, value)

    db.commit()
    db.refresh(ac)
    return ac