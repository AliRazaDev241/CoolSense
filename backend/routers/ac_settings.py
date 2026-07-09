"""API endpoints for AC settings updating and sending control requests to firmware"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias, List
from core.db import get_db
from core.auth import get_current_user
from core.logger import get_logger
import schema
import models
from services import ac_settings as ACsettings_services
from core.rbac import require_permission
from core.resource_resolver import (
    resolve_building_id_from_ac_settings_bulk,
)

auth_logger = get_logger("auth")
app_logger = get_logger("app")
device_logger = get_logger("device")
router = APIRouter(prefix="/ACsettings", tags=["ACsettings"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]


@router.patch(
    "/bulk",
    response_model=schema.ACSettingsBulkResponse,
    responses={
        400: {"description": "AC ids span more than one building"},
        403: {"description": "Not a member of this building, or insufficient role"},
        404: {"description": "One or more AC ids not found"},
        422: {"description": "Validation error"},
    },
)
def change_settings_bulk(
    settings_data: schema.ACSettingsBulkUpdate,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission(
            "ac_settings", "write", resolve_building_id_from_ac_settings_bulk
        )
    ),
):
    """Apply an AC settings change to one or more ACs at once (e.g. group/filter remote control)"""
    try:
        updated_rows = ACsettings_services.upsert_ac_settings_bulk(settings_data, db)
    except HTTPException as e:
        app_logger.error(
            "User %s failed bulk settings update for ACs %s: %s",
            current_user.id,
            settings_data.ac_ids,
            e.detail,
        )
        raise
    app_logger.info(
        "User %s updated settings for ACs %s: %s",
        current_user.id,
        settings_data.ac_ids,
        settings_data.model_dump(exclude_unset=True, exclude={"ac_ids"}),
    )
    return schema.ACSettingsBulkResponse(
        updated=[schema.ACSettingsResponse.model_validate(row) for row in updated_rows]
    )


@router.get(
    "",
    response_model=schema.ACSettingsAggregateResponse,
    responses={
        403: {"description": "Not a member of this building, or insufficient role"},
        404: {"description": "One or more AC ids not found"},
        422: {"description": "ac_ids must contain at least one id"},
    },
)
def get_settings(
    ac_ids: Annotated[List[int], Query(min_length=1)],
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("ac_settings", "read", resolve_building_id_from_ac_settings_bulk)
    ),
):
    """Fetch settings for one or more ACs, for display on the remote.
    A single ac_id returns real values with is_mixed=False everywhere.
    Multiple ac_ids return per-field aggregation; disagreeing fields come back is_mixed=True, value=None."""
    try:
        result = ACsettings_services.get_ac_settings_aggregate(ac_ids, db)
    except HTTPException as e:
        app_logger.error(
            "User %s failed to fetch settings for ACs %s: %s",
            current_user.id,
            ac_ids,
            e.detail,
        )
        raise
    app_logger.info("User %s fetched settings for ACs %s", current_user.id, ac_ids)
    return schema.ACSettingsAggregateResponse(**result)