"""API endpoints for viewing backend log files (admin only)"""
from fastapi import APIRouter, Depends
from typing import Annotated, TypeAlias, Optional
from core.rbac import require_admin
from core.logger import get_logger
import schema
import models
from services import logs as logs_service

logger = get_logger(__name__)
router = APIRouter(prefix="/logs", tags=["Logs"])

RequireAdmin: TypeAlias = Annotated[models.User, Depends(require_admin())]


@router.get("/{log_type}", response_model=schema.LogsResponse)
def get_logs(
    log_type: str,
    current_user: RequireAdmin,
    limit: int = 100,
    level: Optional[str] = None,
    search: Optional[str] = None,
):
    """
    View entries from a backend log file. log_type: app, auth, device, error, or scheduler.
    Returns most-recent-first, optionally filtered by level and/or search text. Admin only.
    """
    entries = logs_service.read_log_entries(log_type, limit=limit, level=level, search=search)
    logger.info("Admin %s viewed %s logs (%s entries)", current_user.id, log_type, len(entries))
    return {"log_type": log_type, "entries": entries}