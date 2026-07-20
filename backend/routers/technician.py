"""API endpoints for admin management of technician accounts"""
from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias
from core.db import get_db
from core.rbac import require_admin
from core.logger import get_logger
import schema
import models
from services import technician as technician_service

logger = get_logger(__name__)
router = APIRouter(prefix="/technician", tags=["Technician"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
RequireAdmin: TypeAlias = Annotated[models.User, Depends(require_admin())]


@router.get("", response_model=list[schema.TechnicianResponse])
def list_technicians(current_user: RequireAdmin, db: DbSession):
    """List all technician accounts. Admin only."""
    technicians = technician_service.list_technicians(db)
    logger.info("Admin %s listed %s technicians", current_user.id, len(technicians))
    return [schema.TechnicianResponse.model_validate(t) for t in technicians]


@router.get("/{technician_id}", response_model=schema.TechnicianResponse)
def get_technician(technician_id: int, current_user: RequireAdmin, db: DbSession):
    """View a single technician account. Admin only."""
    technician = technician_service.get_technician(technician_id, db)
    return schema.TechnicianResponse.model_validate(technician)


@router.post(
    "",
    response_model=schema.TechnicianResponse,
    status_code=status.HTTP_201_CREATED,
    responses={
        400: {"description": "Email already registered or username already taken"},
        403: {"description": "Admin access required"},
        422: {"description": "Validation error"},
    },
)
def create_technician(data: schema.TechnicianCreate, current_user: RequireAdmin, db: DbSession):
    """Create a new technician account. No building membership is assigned. Admin only."""
    new_technician = technician_service.create_technician(data, db)
    logger.info("Admin %s created technician account %s", current_user.id, new_technician.id)
    return schema.TechnicianResponse.model_validate(new_technician)


@router.patch(
    "/{technician_id}",
    response_model=schema.TechnicianResponse,
    responses={
        400: {"description": "Email already registered or username already taken"},
        403: {"description": "Admin access required"},
        404: {"description": "Technician not found"},
        422: {"description": "Validation error"},
    },
)
def update_technician(technician_id: int, data: schema.TechnicianUpdate, current_user: RequireAdmin, db: DbSession):
    """Edit a technician's account. Admin only."""
    updated = technician_service.update_technician(technician_id, data, db)
    logger.info("Admin %s updated technician %s", current_user.id, technician_id)
    return schema.TechnicianResponse.model_validate(updated)

@router.delete(
    "/{technician_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    responses={403: {"description": "Admin access required"}, 404: {"description": "Technician not found"}},
)
def delete_technician(technician_id: int, current_user: RequireAdmin, db: DbSession):
    """Delete a technician account. Admin only."""
    technician_service.delete_technician(technician_id, db)
    logger.info("Admin %s deleted technician %s", current_user.id, technician_id)