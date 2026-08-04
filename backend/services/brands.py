"""Service layer for Brand reference data — read-only lookup used to
populate the brand dropdown when registering/updating an AC. No writes,
no HTTPExceptions needed here since an empty list is a valid result,
not an error."""

from sqlalchemy.orm import Session
from sqlalchemy import asc

import models


def list_brands(db: Session) -> list[models.Brand]:
    """Return all brands, alphabetically by name, for dropdown population."""
    return db.query(models.Brand).order_by(asc(models.Brand.brand_name)).all()