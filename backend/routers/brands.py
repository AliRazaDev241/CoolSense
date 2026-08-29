"""API endpoint for listing AC brands — used to populate the brand
dropdown on the Floor Management / Add AC screen. Read-only reference
data, so it's scoped to "authenticated user" only, not building RBAC —
any logged-in user (member or manager) can see the brand list even if
only managers can act on it via POST /ac/."""
from fastapi import APIRouter, Depends
from fastapi.exceptions import HTTPException
from typing import Annotated, TypeAlias
from sqlalchemy.orm import Session

from core.db import get_db
from core.auth import get_current_user  # ADJUST if your auth dependency lives elsewhere
from core.logger import get_logger
import schema
import models
from services import brands as brands_service

logger = get_logger(__name__)
router = APIRouter(prefix="/brands", tags=["Brands"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]



@router.post("/register", response_model=schema.BrandRegisterResponse)
def register_brand(payload: schema.BrandRegisterRequest, db: Session = Depends(get_db)):
    try:
        brand, ir_codes = brand_service.register_brand(db, payload)
    except HTTPException as e:
        logger.warning(f"Brand registration rejected for brand_name={payload.brand_name}: {e.detail}")
        raise
 
    logger.info(
        f"Brand registered brand_id={brand.id} brand_name={brand.brand_name} "
        f"codes={len(ir_codes)}"
    )
    return schema.BrandRegisterResponse(
        brand_id=brand.id,
        brand_name=brand.brand_name,
        codes_registered=len(ir_codes),
        ir_codes=ir_codes,
    )


@router.get("/", response_model=list[schema.BrandResponse])
def list_brands(current_user: CurrentUser, db: DbSession):
    """List all brands for dropdown selection. Any authenticated user."""
    brands = brands_service.list_brands(db)
    logger.info("User %s listed %s brands", current_user.id, len(brands))
    return brands