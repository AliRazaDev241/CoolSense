"""AC services - device listing, creation, and removal"""
from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from models import AC, ACSettings, Brand, User
from schema import ACCreate, ACUpdate


def _get_brand(brand_name: str, db: Session) -> Brand:
    """Brands are a fixed lookup table now (ir_codes hang off brand_id),
    so unlike device_name we don't silently create new ones here."""
    brand = db.query(Brand).filter(Brand.brand_name.ilike(brand_name)).first()
    if not brand:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Unknown brand '{brand_name}'",
        )
    return brand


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

    brand = _get_brand(ac_data.brand, db)

    new_ac = AC(
        owner_user_id=current_user.id,
        floor_id=ac_data.floor_id,
        device_name=ac_data.device_name,
        brand_id=brand.id,
        model=ac_data.model,
        is_setup_complete=False,
    )
    db.add(new_ac)
    db.commit()
    db.refresh(new_ac)
    new_ac.brand = brand.brand_name  # stitched plain attr for ACListResponse
    return new_ac


def list_ac_by_floor(floor_id: int, db: Session, search: Optional[str] = None) -> List[AC]:
    """Return all ACs belonging to a given floor, with live status from
    ac_settings where it exists, and brand name joined from brands."""
    query = (
        db.query(AC, ACSettings.is_power_on, ACSettings.temperature, Brand.brand_name)
        .join(Brand, Brand.id == AC.brand_id)
        .outerjoin(ACSettings, ACSettings.ac_id == AC.id)
        .filter(AC.floor_id == floor_id)
    )
    if search:
        query = query.filter(AC.device_name.ilike(f"%{search}%"))

    results = []
    for ac, is_power_on, temperature, brand_name in query.all():
        ac.is_power_on = is_power_on
        ac.temperature = float(temperature) if temperature is not None else None
        ac.brand = brand_name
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

    brand_name = None
    if "brand" in update_fields:
        brand = _get_brand(update_fields.pop("brand"), db)
        ac.brand_id = brand.id
        brand_name = brand.brand_name

    for field, value in update_fields.items():
        setattr(ac, field, value)

    db.commit()
    db.refresh(ac)

    ac.brand = brand_name or db.query(Brand).filter(Brand.id == ac.brand_id).first().brand_name
    return ac