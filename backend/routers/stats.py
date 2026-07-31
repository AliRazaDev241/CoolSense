"""API endpoints for the building stats/reports page"""
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from typing import Annotated, TypeAlias
from core.db import get_db
from core.rbac import require_permission
from core.resource_resolver import resolve_building_id_from_query
from core.logger import get_logger
import schema
import models
from services import stats as stats_service

logger = get_logger(__name__)
router = APIRouter(prefix="/stats", tags=["Stats"])

DbSession: TypeAlias = Annotated[Session, Depends(get_db)]

@router.get(
    "/available-filters",
    response_model=schema.AvailableFiltersResponse,
    responses={403: {"description": "Not a member of this building, or insufficient role"}},
)
def get_stats_available_filters(
    building_id: int,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("reports", "read", resolve_building_id_from_query)
    ),
):
    filters = stats_service.get_available_filters(building_id, db)
    logger.info("User %s fetched available stats filters for building %s", current_user.id, building_id)
    return schema.AvailableFiltersResponse(available_filters=filters)

@router.get(
    "/summary",
    response_model=schema.StatsSummaryResponse,
    responses={403: {"description": "Not a member of this building, or insufficient role"}},
)
def get_stats_summary(
    building_id: int,
    filter: schema.FilterPeriod,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("reports", "read", resolve_building_id_from_query)
    ),
):
    result = stats_service.get_summary(building_id, filter, db)
    logger.info("User %s fetched stats summary for building %s (%s)", current_user.id, building_id, filter)
    return schema.StatsSummaryResponse(**result)


@router.get(
    "/trend",
    response_model=schema.StatsTrendResponse,
    responses={403: {"description": "Not a member of this building, or insufficient role"}},
)
def get_stats_trend(
    building_id: int,
    filter: schema.FilterPeriod,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("reports", "read", resolve_building_id_from_query)
    ),
):
    points = stats_service.get_trend(building_id, filter, db)
    logger.info("User %s fetched stats trend for building %s (%s)", current_user.id, building_id, filter)
    return schema.StatsTrendResponse(points=points)


@router.get(
    "/by-floor",
    response_model=schema.StatsByFloorResponse,
    responses={403: {"description": "Not a member of this building, or insufficient role"}},
)
def get_stats_by_floor(
    building_id: int,
    filter: schema.FilterPeriod,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("reports", "read", resolve_building_id_from_query)
    ),
):
    floors = stats_service.get_by_floor(building_id, filter, db)
    logger.info("User %s fetched stats by-floor for building %s (%s)", current_user.id, building_id, filter)
    return schema.StatsByFloorResponse(floors=floors)


@router.get(
    "/by-hour",
    response_model=schema.StatsByHourResponse,
    responses={403: {"description": "Not a member of this building, or insufficient role"}},
)
def get_stats_by_hour(
    building_id: int,
    filter: schema.FilterPeriod,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("reports", "read", resolve_building_id_from_query)
    ),
):
    hours = stats_service.get_by_hour(building_id, filter, db)
    logger.info("User %s fetched stats by-hour for building %s (%s)", current_user.id, building_id, filter)
    return schema.StatsByHourResponse(hours=hours)


@router.get(
    "/comparison",
    response_model=schema.StatsComparisonResponse,
    responses={403: {"description": "Not a member of this building, or insufficient role"}},
)
def get_stats_comparison(
    building_id: int,
    filter: schema.FilterPeriod,
    db: DbSession,
    current_user: models.User = Depends(
        require_permission("reports", "read", resolve_building_id_from_query)
    ),
):
    comparisons = stats_service.get_comparison(building_id, filter, db)
    logger.info("User %s fetched stats comparison for building %s (%s)", current_user.id, building_id, filter)
    return schema.StatsComparisonResponse(comparisons=comparisons)