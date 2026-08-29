"""Service layer for Brand reference data — read-only lookup used to
populate the brand dropdown when registering/updating an AC. No writes,
no HTTPExceptions needed here since an empty list is a valid result,
not an error."""

from typing import List, Tuple

from fastapi import  HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import asc, func

import models
import schema

def register_brand(
    db: Session, payload: schema.BrandRegisterRequest
) -> Tuple[models.Brand, List[models.IRCode]]:
    # Normalize for lookup: strip stray whitespace and match case-insensitively
    # so "Haier", " haier ", and "HAIER" all resolve to the same brand row.
    # We intentionally don't force a case convention (e.g. .title()) on the
    # stored value — that would mangle names like "LG" into "Lg". Whatever
    # casing wins the FIRST registration is what sticks for that brand.
    clean_name = payload.brand_name.strip()
 
    brand = (
        db.query(models.Brand)
        .filter(func.lower(models.Brand.brand_name) == clean_name.lower())
        .first()
    )
 
    if brand is None:
        brand = models.Brand(brand_name=clean_name)
        db.add(brand)
        try:
            db.flush()  # need brand.id before creating IRCode rows
        except Exception:
            db.rollback()
            raise HTTPException(status_code=500, detail="Failed to create brand")
 
    saved_codes: List[models.IRCode] = []
 
    for code in payload.ir_codes:
        clean_command_name = code.command_name.strip()
 
        existing = (
            db.query(models.IRCode)
            .filter(
                models.IRCode.brand_id == brand.id,
                func.lower(models.IRCode.command_name) == clean_command_name.lower(),
            )
            .first()
        )
 
        if existing is not None:
            # UPSERT: re-registering an existing command overwrites it.
            # ASSUMPTION: change this block to `raise HTTPException(400, ...)`
            # instead if duplicate commands should be rejected rather than replaced.
            existing.raw_data = code.raw_data
            existing.protocol = code.protocol
            existing.frequency = code.frequency
            existing.is_verified = code.is_verified
            saved_codes.append(existing)
        else:
            new_code = models.IRCode(
                brand_id=brand.id,
                command_name=clean_command_name,
                raw_data=code.raw_data,
                protocol=code.protocol,
                frequency=code.frequency,
                is_verified=code.is_verified,
            )
            db.add(new_code)
            saved_codes.append(new_code)
 
    try:
        db.commit()
        db.refresh(brand)
        for c in saved_codes:
            db.refresh(c)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to register brand IR codes")
 
    return brand, saved_codes
 


def list_brands(db: Session) -> list[models.Brand]:
    """Return all brands, alphabetically by name, for dropdown population."""
    return db.query(models.Brand).order_by(asc(models.Brand.brand_name)).all()