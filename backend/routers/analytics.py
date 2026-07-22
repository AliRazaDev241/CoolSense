"""API endpoints for admin device and user analytics"""
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias
from core.db import get_db
from core.rbac import require_admin
from core.logger import get_logger
import schema
import models
from services import admin_analytics as analytics_service

logger = get_logger(__name__)
router = APIRouter(prefix="/analytics", tags=["Analytics"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
RequireAdmin: TypeAlias = Annotated[models.User, Depends(require_admin())]


@router.get("/devices", response_model=schema.DeviceAnalyticsResponse)
def device_analytics(current_user: RequireAdmin, db: DbSession):
    """Total devices, online devices, and today's energy usage. Admin only."""
    data = analytics_service.get_device_analytics(db)
    logger.info("Admin %s viewed device analytics", current_user.id)
    return data


@router.get("/users", response_model=schema.UserAnalyticsResponse)
def user_analytics(current_user: RequireAdmin, db: DbSession):
    """Monthly new-user growth, last 7 months. Admin only."""
    data = analytics_service.get_user_growth(db)
    logger.info("Admin %s viewed user analytics", current_user.id)
    return data