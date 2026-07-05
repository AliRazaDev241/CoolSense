
@router.post(
    "/building",
    response_model=schema.BuildingResponse,
    responses={
        422: {"description": "Validation error"},
    },
)
def create_building(
    building_data: schema.BuildingCreate,
    current_user: CurrentUser,
    db: DbSession,
):
    """Create a new building. Also marks user onboardinf as complete"""

    new_building = auth_service.create_building(building_data, current_user, db)

    logger.info(
        "User %s created building %s (%s)",
        current_user.id,
        new_building.id,
        new_building.type,
    )

    return schema.BuildingResponse.model_validate(new_building)


@router.post(
    "/building/join",
    response_model=schema.MemberResponse,
    responses={
        400: {"description": "Invalid, expired, or fully used invite code"},
        422: {"description": "Validation error"},
    },
)
def join_building(
    invite_data: schema.InviteJoin,
    current_user: CurrentUser,
    db: DbSession,
):
    """Join a building using an invite code. also marks the user onboarding as complete"""

    member = auth_service.join_building_with_invite(
        invite_data.invite_code, current_user, db
    )

    if not member:
        logger.warning(
            "User %s failed to join building with invite code: %s",
            current_user.id,
            invite_data.invite_code,
        )
        raise HTTPException(
            status_code=400,
            detail="Invalid, expired, or fully used invite code",
        )

    logger.info(
        "User %s joined building %s via invite code",
        current_user.id,
        member.building_id,
    )

    return schema.MemberResponse.model_validate(member)
