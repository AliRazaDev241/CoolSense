"""API endpoints for authentication (register/login/me)"""

# from fastapi import APIRouter, Depends, HTTPException
from fastapi import APIRouter, Depends, HTTPException
from fastapi.responses import HTMLResponse

# newly added for firebase Authentication
from core.firebase import verify_google_id_token


from sqlalchemy.orm import Session
from core.db import get_db
# from core.auth import create_access_token, get_current_user
from core.auth import (
    create_access_token,
    get_current_user,
    get_password_hash
)
from core.logger import get_logger
from typing import Annotated, TypeAlias
import schema
import models
from services import auth as auth_service
from services.email import send_email
# from services.password_reset import create_reset_token


from services.password_reset import (
    create_reset_token,
    verify_reset_token,
    delete_reset_token
)

logger = get_logger("auth")
router = APIRouter(prefix="/auth", tags=["Auth"])
DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]


@router.post(
    "/register",
    response_model=schema.AuthResponse,
    responses={
        400: {"description": "Email already registered"},
        422: {"description": "Validation error"},
    },
)
def register(user: schema.UserRegister, db: DbSession):
    """Register a new user"""

    existing = auth_service.get_user_by_email(user.email, db)
    if existing:
        logger.warning("Registration attempt with existing email: %s", user.email)
        raise HTTPException(status_code=400, detail="Email already registered")

    existing_username = auth_service.get_user_by_username(user.username, db)
    if existing_username:
        raise HTTPException(status_code=400, detail="Username already taken")
        
    new_user = auth_service.create_user(user, db)
    user_response = schema.UserResponse.model_validate(new_user)
    token = create_access_token(new_user)

    return schema.AuthResponse(
        token=schema.Token(access_token=token),
        user=user_response,
    )


@router.post(
    "/login",
    response_model=schema.AuthResponse,
    responses={
        401: {"description": "Invalid email or password"},
    },
)
def login(credentials: schema.UserLogin, db: DbSession):
    """Login an existing user"""

    user = auth_service.authenticate_user(credentials.email, credentials.password, db)
    if not user:
        logger.warning("Failed login attempt for email: %s", credentials.email)
        raise HTTPException(status_code=401, detail="Invalid email or password")

    user_response = schema.UserResponse.model_validate(user)
    token = create_access_token(user)

    return schema.AuthResponse(
        token=schema.Token(access_token=token),
        user=user_response,
    )


@router.get("/me", response_model=schema.MeResponse)
def get_me(current_user: CurrentUser, db: DbSession):
    """Return the logged-in user's identity, role tier, and building (if any). Works for all account types."""
    context = auth_service.resolve_user_context(current_user, db)
    return schema.MeResponse(
        id=current_user.id,
        username=current_user.username,
        email=current_user.email,
        onboarding_completed=current_user.onboarding_completed,
        **context,
    )


@router.get("/test-email")
async def test_email():

    await send_email(
        "rameensiddiqui79@gmail.com",
        "CoolSense Test Email",
        "If you received this, Gmail SMTP is working."
    )

    return {
        "message": "Email sent successfully"
    }

@router.post("/forgot-password")
async def forgot_password(
    request: schema.ForgotPasswordRequest,
    db: DbSession
):
    user = auth_service.get_user_by_email(request.email, db)

    # Do not reveal whether an email exists (security best practice)
    if not user:
        return {
            "message": "If this email exists, a reset link has been sent"
        }

    # Create password reset token
    token = create_reset_token(user.id)


    reset_link = f"https://ethically-equator-stylishly.ngrok-free.dev/auth/reset-redirect?token={token}"
    

    # Send email
    await send_email(
        user.email,
        "CoolSense Password Reset",
        f"""
<h3>Hello {user.username}</h3>

<p>You requested a password reset for your CoolSense account.</p>

<p>
Click the link below to reset your password:
</p>

<p>
<a href="{reset_link}">
Reset Password
</a>
</p>

<p>This link expires in 15 minutes.</p>

<p>
If you did not request this, you can safely ignore this email.
</p>
"""
    )

    return {
        "message": "If this email exists, a reset link has been sent"
    }
@router.post("/reset-password")
async def reset_password(
    request: schema.ResetPasswordRequest,
    db: DbSession
):
    user_id = verify_reset_token(request.token)

    if not user_id:
        raise HTTPException(
            status_code=400,
            detail="Invalid or expired reset token"
        )

    user = db.query(models.User).filter(
        models.User.id == user_id
    ).first()

    if not user:
        raise HTTPException(
            status_code=404,
            detail="User not found"
        )

    user.password_hash = get_password_hash(
        request.new_password
    )

    db.commit()

    delete_reset_token(request.token)

    return {
        "message": "Password updated successfully"
    }


@router.get("/reset-redirect")
async def reset_redirect(token: str):
    deep_link = f"coolsense://reset-password?token={token}"
    html = f"""
    <!DOCTYPE html>
    <html>
      <head><meta http-equiv="refresh" content="0;url={deep_link}"></head>
      <body style="font-family: sans-serif; text-align: center; padding-top: 50px;">
        <p>Opening CoolSense...</p>
        <p>If nothing happens, <a href="{deep_link}">tap here</a>.</p>
      </body>
    </html>
    """
    return HTMLResponse(content=html)

#newly added for firebase Authentication
@router.post(
    "/google",
    response_model=schema.AuthResponse,
    responses={
        401: {"description": "Invalid Google token or unverified email conflict"},
        400: {"description": "Google account missing email"},
    },
)
def google_auth(payload: schema.GoogleAuthRequest, db: DbSession):
    """Sign in or sign up using a Firebase-verified Google identity.
    Returns the same AuthResponse shape as /auth/login — onboarding/building
    state is resolved the normal way via /auth/me."""

    decoded = verify_google_id_token(payload.id_token)

    try:
        user = auth_service.authenticate_or_create_google_user(decoded, db)
    except PermissionError as e:
        raise HTTPException(status_code=401, detail=str(e))
    except ValueError as e:
        raise HTTPException(status_code=400, detail=str(e))

    user_response = schema.UserResponse.model_validate(user)
    token = create_access_token(user)

    return schema.AuthResponse(
        token=schema.Token(access_token=token),
        user=user_response,
    )

@router.patch("/username", response_model=schema.UserResponse)
def update_username(payload: schema.UsernameUpdate, current_user: CurrentUser, db: DbSession):
    """Change the logged-in user's username."""
    updated_user = auth_service.update_username(current_user, payload.username, db)
    return schema.UserResponse.model_validate(updated_user)


@router.patch("/password")
def update_password(payload: schema.PasswordUpdate, current_user: CurrentUser, db: DbSession):
    """Change the logged-in user's password."""
    auth_service.update_password(current_user, payload.current_password, payload.new_password, db)
    return {"message": "Password updated successfully"}