"""API endpoints for on-demand device health checks and status (admin only)"""
from fastapi import APIRouter, Depends
from typing import Annotated, TypeAlias
from sqlalchemy.orm import Session

from core.db import get_db
from core.rbac import require_admin
from core.logger import get_logger
import models
from services import device_health as device_health_service

logger = get_logger(__name__)
router = APIRouter(prefix="/device-health", tags=["Device Health"])

RequireAdmin: TypeAlias = Annotated[models.User, Depends(require_admin())]
DbSession: TypeAlias = Annotated[Session, Depends(get_db)]


@router.get("/status")
def get_status(current_user: RequireAdmin, db: DbSession):
    return device_health_service.get_current_status(db)


@router.post("/check-now", status_code=204)
def check_now(current_user: RequireAdmin, db: DbSession):
    device_health_service.check_device_health(db)
    logger.info("Admin %s manually triggered a device health check", current_user.id)