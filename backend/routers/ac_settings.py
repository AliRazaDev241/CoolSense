"""API endpoints for AC settings updating and sending control requests to firmware"""
from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias, List
from core.db import get_db
from core.logger import get_logger
import schema
import models
from services import ac_settings as ACsettings_services
from core.rbac import require_permission
from core.resource_resolver import (
    resolve_building_id_from_ac_settings_bulk,
    resolve_building_id_from_ac_ids_query,
    resolve_building_id_from_ac,
)

app_logger = get_logger("app")
router = APIRouter(prefix="/ACsettings", tags=["ACsettings"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
RequireACSettingsWrite: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("ac_settings", "write", resolve_building_id_from_ac_settings_bulk)),
]
RequireACSettingsRead: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("ac_settings", "read", resolve_building_id_from_ac_ids_query)),
]
RequireACSettingsReadSingle: TypeAlias = Annotated[
    models.User,
    Depends(require_permission("ac_settings", "read", resolve_building_id_from_ac)),
]

@router.patch("/bulk", response_model=schema.ACSettingsBulkResponse)
def update_ac_settings_bulk(
    payload: schema.ACSettingsBulkUpdate,
    db: Session = Depends(get_db),
    current_user: models.User = Depends(
        require_permission("ac_settings", "write", resolve_building_id_from_ac_settings_bulk)
    ),
):
    try:
        result = ACsettings_services.upsert_ac_settings_bulk(payload, current_user, db)
    except HTTPException as e:
        app_logger.warning(f"User {current_user.id} bulk settings update rejected: {e.detail}")
        raise

    succeeded = [r["ac_id"] for r in result["results"] if r["committed"]]
    failed = [r["ac_id"] for r in result["results"] if not r["committed"]]
    app_logger.info(
        f"User {current_user.id} bulk settings update: "
        f"succeeded={succeeded} failed={failed}"
    )

    return schema.ACSettingsBulkResponse(
        updated=[schema.ACSettingsResponse.model_validate(row) for row in result["updated"]],
        results=[schema.ACSettingsBulkResultItem(**r) for r in result["results"]],
    )

@router.get(
    "/bulk",
    response_model=schema.ACSettingsAggregateResponse,
    responses={
        403: {"description": "Not a member of this building, or insufficient role"},
        404: {"description": "One or more AC ids not found"},
        422: {"description": "ac_ids must contain at least one id"},
    },
)
def get_settings(
    ac_ids: Annotated[List[int], Query(min_length=1)],
    current_user: RequireACSettingsRead,
    db: DbSession,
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

@router.get(
    "/{ac_id}",
    response_model=schema.ACSettingsResponse,
    responses={
        403: {"description": "Not a member of this building, or insufficient role"},
        404: {"description": "AC not found, or has no settings yet"},
    },
)
def get_settings_single(
    ac_id: int,
    current_user: RequireACSettingsReadSingle,
    db: DbSession,
):
    """Fetch current settings for a single AC."""
    try:
        settings_row = ACsettings_services.get_ac_settings_single(ac_id, db)
    except HTTPException as e:
        app_logger.error(
            "User %s failed to fetch settings for AC %s: %s",
            current_user.id, ac_id, e.detail,
        )
        raise
    app_logger.info("User %s fetched settings for AC %s", current_user.id, ac_id)
    return schema.ACSettingsResponse.model_validate(settings_row)