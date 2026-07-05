def authenticate_user(email: str, password: str, db: Session) -> Optional[User]:
    """Authenticate a user by email and password"""
    user = get_user_by_email(email, db)
    if not user:
        return None
    if not verify_password(password, user.password_hash):
        return None
    return user

def get_current_user(
    token: Annotated[str, Depends(oauth2_scheme)],
    db: Annotated[Session, Depends(get_db)],
) -> User:
    """Get the current user from a JWT token"""
    payload = verify_token(token)
    if not payload:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid or expired token",
            headers={"WWW-Authenticate": "Bearer"},
        )

    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token payload",
            headers={"WWW-Authenticate": "Bearer"},
        )

    user = get_user_by_id(int(user_id), db)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found",
            headers={"WWW-Authenticate": "Bearer"},
        )

    return user

def get_role_by_name(role_name: str, db: Session) -> Optional[Role]:
    """Get a role by name"""
    return db.query(Role).filter(Role.role_name == role_name).first()


def user_manages_building(user_id: int, building_id: int, db: Session) -> bool:
    """Check if a user is a manager/owner of a building"""

    manager_roles = ["home_owner", "office_manager"]

    member = (
        db.query(Member)
        .join(Role)
        .filter(
            Member.user_id == user_id,
            Member.building_id == building_id,
            Member.is_active == True,
            Role.role_name.in_(manager_roles),
        )
        .first()
    )

    return member is not None


def generate_invite_code() -> str:
    """Generate a random invite code"""
    return secrets.token_urlsafe(6)[:6].upper()


def create_invite(invite_data: InviteCreate, current_user: User, db: Session) -> Invite:
    """
    Create an invite for a building.
    Role is determined automatically based on building type.
    The invite code is always generated server-side (never supplied by the client).
    """

    building = db.query(Building).filter(Building.id == invite_data.building_id).first()
    if not building:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Building not found"
        )

    role_name = "family_member" if building.type == "home" else "employee"
    target_role = get_role_by_name(role_name, db)
    if not target_role:
        raise HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail=f"Role '{role_name}' not found in database",
        )

    invite_code = generate_invite_code()

    while db.query(Invite).filter(Invite.invite_code == invite_code).first():
        invite_code = generate_invite_code()

    new_invite = Invite(
        building_id=invite_data.building_id,
        invited_by=current_user.id,
        role_id=target_role.id,
        invite_code=invite_code,
        invite_type=invite_data.invite_type,
        email=invite_data.email,
        status="pending",
        max_uses=invite_data.max_uses,
        use_count=0,
        expires_at=invite_data.expires_at,
        used_by=[],
    )

    db.add(new_invite)
    db.commit()
    db.refresh(new_invite)

    logger.info(f"Invite created: {invite_code} for building {invite_data.building_id}")
    return new_invite



def get_role_by_id(role_id: int, db: Session) -> Optional[Role]:
    """Get a role by ID"""
    return db.query(Role).filter(Role.id == role_id).first()
