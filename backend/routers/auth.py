# """API endpoints for authentication (register/login/me)"""

# # from fastapi import APIRouter, Depends, HTTPException
# from fastapi import APIRouter, Depends, HTTPException
# from fastapi.responses import HTMLResponse

# # newly added for firebase Authentication
# from core.firebase import verify_google_id_token


# from sqlalchemy.orm import Session
# from core.db import get_db
# # from core.auth import create_access_token, get_current_user
# from core.auth import (
#     create_access_token,
#     get_current_user,
#     get_password_hash
# )
# from core.logger import get_logger
# from typing import Annotated, TypeAlias
# import schema
# import models
# from services import auth as auth_service
# from services.email import send_email
# # from services.password_reset import create_reset_token


# from services.password_reset import (
#     create_reset_token,
#     verify_reset_token,
#     delete_reset_token
# )

# logger = get_logger("auth")
# router = APIRouter(prefix="/auth", tags=["Auth"])
# DbSession: TypeAlias = Annotated[Session, Depends(get_db)]
# CurrentUser: TypeAlias = Annotated[models.User, Depends(get_current_user)]


# @router.post(
#     "/register",
#     response_model=schema.AuthResponse,
#     responses={
#         400: {"description": "Email already registered"},
#         422: {"description": "Validation error"},
#     },
# )
# def register(user: schema.UserRegister, db: DbSession):
#     """Register a new user"""

#     existing = auth_service.get_user_by_email(user.email, db)
#     if existing:
#         logger.warning("Registration attempt with existing email: %s", user.email)
#         raise HTTPException(status_code=400, detail="Email already registered")

#     existing_username = auth_service.get_user_by_username(user.username, db)
#     if existing_username:
#         raise HTTPException(status_code=400, detail="Username already taken")
        
#     new_user = auth_service.create_user(user, db)
#     user_response = schema.UserResponse.model_validate(new_user)
#     token = create_access_token(new_user)

#     return schema.AuthResponse(
#         token=schema.Token(access_token=token),
#         user=user_response,
#     )


# @router.post(
#     "/login",
#     response_model=schema.AuthResponse,
#     responses={
#         401: {"description": "Invalid email or password"},
#     },
# )
# def login(credentials: schema.UserLogin, db: DbSession):
#     """Login an existing user"""

#     user = auth_service.authenticate_user(credentials.email, credentials.password, db)
#     if not user:
#         logger.warning("Failed login attempt for email: %s", credentials.email)
#         raise HTTPException(status_code=401, detail="Invalid email or password")

#     user_response = schema.UserResponse.model_validate(user)
#     token = create_access_token(user)

#     return schema.AuthResponse(
#         token=schema.Token(access_token=token),
#         user=user_response,
#     )


# @router.get("/me", response_model=schema.MeResponse)
# def get_me(current_user: CurrentUser, db: DbSession):
#     """Return the logged-in user's identity, role tier, and building (if any). Works for all account types."""
#     context = auth_service.resolve_user_context(current_user, db)
#     return schema.MeResponse(
#         id=current_user.id,
#         username=current_user.username,
#         email=current_user.email,
#         onboarding_completed=current_user.onboarding_completed,
#         **context,
#     )


# @router.get("/test-email")
# async def test_email():

#     await send_email(
#         "rameensiddiqui79@gmail.com",
#         "CoolSense Test Email",
#         "If you received this, Gmail SMTP is working."
#     )

#     return {
#         "message": "Email sent successfully"
#     }

# @router.post("/forgot-password")
# async def forgot_password(
#     request: schema.ForgotPasswordRequest,
#     db: DbSession
# ):
#     user = auth_service.get_user_by_email(request.email, db)

#     # Do not reveal whether an email exists (security best practice)
#     if not user:
#         return {
#             "message": "If this email exists, a reset link has been sent"
#         }

#     # Create password reset token
#     token = create_reset_token(user.id)


#     reset_link = f"https://ethically-equator-stylishly.ngrok-free.dev/auth/reset-redirect?token={token}"
    

#     # Send email
#     await send_email(
#         user.email,
#         "CoolSense Password Reset",
#         f"""
# <h3>Hello {user.username}</h3>

# <p>You requested a password reset for your CoolSense account.</p>

# <p>
# Click the link below to reset your password:
# </p>

# <p>
# <a href="{reset_link}">
# Reset Password
# </a>
# </p>

# <p>This link expires in 15 minutes.</p>

# <p>
# If you did not request this, you can safely ignore this email.
# </p>
# """
#     )

#     return {
#         "message": "If this email exists, a reset link has been sent"
#     }
# @router.post("/reset-password")
# async def reset_password(
#     request: schema.ResetPasswordRequest,
#     db: DbSession
# ):
#     user_id = verify_reset_token(request.token)

#     if not user_id:
#         raise HTTPException(
#             status_code=400,
#             detail="Invalid or expired reset token"
#         )

#     user = db.query(models.User).filter(
#         models.User.id == user_id
#     ).first()

#     if not user:
#         raise HTTPException(
#             status_code=404,
#             detail="User not found"
#         )

#     user.password_hash = get_password_hash(
#         request.new_password
#     )

#     db.commit()

#     delete_reset_token(request.token)

#     return {
#         "message": "Password updated successfully"
#     }


# @router.get("/reset-redirect")
# async def reset_redirect(token: str):
#     deep_link = f"coolsense://reset-password?token={token}"
#     html = f"""
#     <!DOCTYPE html>
#     <html>
#       <head><meta http-equiv="refresh" content="0;url={deep_link}"></head>
#       <body style="font-family: sans-serif; text-align: center; padding-top: 50px;">
#         <p>Opening CoolSense...</p>
#         <p>If nothing happens, <a href="{deep_link}">tap here</a>.</p>
#       </body>
#     </html>
#     """
#     return HTMLResponse(content=html)

# #newly added for firebase Authentication
# @router.post(
#     "/google",
#     response_model=schema.AuthResponse,
#     responses={
#         401: {"description": "Invalid Google token or unverified email conflict"},
#         400: {"description": "Google account missing email"},
#     },
# )
# def google_auth(payload: schema.GoogleAuthRequest, db: DbSession):
#     """Sign in or sign up using a Firebase-verified Google identity.
#     Returns the same AuthResponse shape as /auth/login — onboarding/building
#     state is resolved the normal way via /auth/me."""

#     decoded = verify_google_id_token(payload.id_token)

#     try:
#         user = auth_service.authenticate_or_create_google_user(decoded, db)
#     except PermissionError as e:
#         raise HTTPException(status_code=401, detail=str(e))
#     except ValueError as e:
#         raise HTTPException(status_code=400, detail=str(e))

#     user_response = schema.UserResponse.model_validate(user)
#     token = create_access_token(user)

#     return schema.AuthResponse(
#         token=schema.Token(access_token=token),
#         user=user_response,
#     )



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
        "Reset Your CoolSense Password",
        f"""
<!DOCTYPE html>
<html>
<body style="margin:0; padding:0; background-color:#0B0E14; font-family:'Segoe UI', Roboto, Helvetica, Arial, sans-serif;">
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background-color:#0B0E14; padding:40px 0;">
    <tr>
      <td align="center">
        <table role="presentation" width="480" cellpadding="0" cellspacing="0" style="background-color:#161A23; border-radius:16px; overflow:hidden; box-shadow:0 8px 30px rgba(0,0,0,0.5); border:1px solid #232838;">

          <!-- Header -->
          <tr>
            <td style="background:linear-gradient(135deg, #1E2A4A, #0B0E14); padding:36px 32px; text-align:center; border-bottom:2px solid #22D3EE;">
              <h1 style="margin:0; color:#ffffff; font-size:24px; letter-spacing:1px;">Cool<span style="color:#22D3EE;">Sense</span></h1>
            </td>
          </tr>

          <!-- Body -->
          <tr>
            <td style="padding:40px 40px 32px;">
              <h2 style="margin-top:0; color:#F3F4F6; font-size:20px;">Hi {user.username} 👋</h2>
              <p style="color:#9CA3AF; font-size:15px; line-height:1.7;">
                We received a request to reset the password for your CoolSense account.
                Click the button below to choose a new one.
              </p>

              <div style="text-align:center; margin:32px 0;">
                <a href="{reset_link}"
                   style="background-color:#22D3EE; color:#0B0E14; text-decoration:none;
                          padding:14px 34px; border-radius:8px; font-size:16px; font-weight:700;
                          display:inline-block; letter-spacing:0.3px;">
                  Reset Password
                </a>
              </div>

              <p style="color:#6B7280; font-size:13px; line-height:1.6;">
                This link will expire in <strong style="color:#9CA3AF;">15 minutes</strong>. If you didn't request a password reset,
                you can safely ignore this email — your password will remain unchanged.
              </p>

              <hr style="border:none; border-top:1px solid #232838; margin:28px 0;">

              <p style="color:#4B5563; font-size:12px; line-height:1.5;">
                If the button above doesn't work, copy and paste this link into your browser:<br>
                <a href="{reset_link}" style="color:#22D3EE; word-break:break-all;">{reset_link}</a>
              </p>
            </td>
          </tr>

          <!-- Footer -->
          <tr>
            <td style="background-color:#0B0E14; padding:22px; text-align:center; border-top:1px solid #232838;">
              <p style="margin:0; color:#4B5563; font-size:12px;">
                © 2026 CoolSense. All rights reserved.
              </p>
            </td>
          </tr>

        </table>
      </td>
    </tr>
  </table>
</body>
</html>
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
      <head>
        <meta http-equiv="refresh" content="0;url={deep_link}">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
      </head>
      <body style="margin:0; padding:0; background-color:#0B0E14; font-family:'Segoe UI', Roboto, Helvetica, Arial, sans-serif; display:flex; align-items:center; justify-content:center; height:100vh; text-align:center;">
        <div style="background:#161A23; padding:44px 34px; border-radius:16px; box-shadow:0 8px 30px rgba(0,0,0,0.5); max-width:340px; border:1px solid #232838;">
          <div style="width:56px; height:56px; background:linear-gradient(135deg, #22D3EE, #0EA5E9); border-radius:50%; margin:0 auto 22px; display:flex; align-items:center; justify-content:center; box-shadow:0 0 20px rgba(34,211,238,0.35);">
            <span style="color:#0B0E14; font-size:24px;">🔒</span>
          </div>
          <h2 style="margin:0 0 8px; color:#F3F4F6; font-size:18px;">Opening CoolSense...</h2>
          <p style="color:#6B7280; font-size:14px; line-height:1.5; margin:0 0 26px;">
            You're being redirected to reset your password.
          </p>
          <a href="{deep_link}"
             style="background-color:#22D3EE; color:#0B0E14; text-decoration:none; padding:12px 28px; border-radius:8px; font-size:14px; font-weight:700; display:inline-block;">
            Tap here if it didn't open
          </a>
        </div>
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

