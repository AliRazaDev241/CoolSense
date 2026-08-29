
"""Firebase Admin SDK setup and Google ID token verification"""

import os
from pathlib import Path
import firebase_admin
from firebase_admin import credentials, auth as firebase_auth
from firebase_admin import exceptions as firebase_exceptions
from fastapi import HTTPException, status
from dotenv import load_dotenv
import traceback
from core.logger import get_logger

load_dotenv(dotenv_path=Path(__file__).parent.parent / ".env")

logger = get_logger("firebase")

_cred_path = os.getenv("FIREBASE_SERVICE_ACCOUNT_PATH")
if not _cred_path:
    logger.critical("FIREBASE_SERVICE_ACCOUNT_PATH not set in environment variables!")
    raise RuntimeError("FIREBASE_SERVICE_ACCOUNT_PATH not set in environment variables!")

if not firebase_admin._apps:
    try:
        cred = credentials.Certificate(_cred_path)
        firebase_admin.initialize_app(cred)
        logger.info("Firebase Admin SDK initialized successfully")
    except Exception as e:
        logger.critical("Firebase Admin SDK failed to initialize: %s", e, exc_info=True)
        raise

    # Warm-up: trigger Google's public cert fetch now, at startup,
    # instead of on the first real user's sign-in request.
    try:
        firebase_auth.verify_id_token("warmup-invalid-token")
    except Exception:
        # This will always "fail" since the token is fake —
        # we only care that it forced the cert fetch/cache.
        pass


def verify_google_id_token(id_token: str) -> dict:
    """
    Verify a Firebase ID token (issued client-side after Google sign-in).
    Returns decoded claims: {uid, email, email_verified, name, firebase: {sign_in_provider}, ...}
    Raises HTTPException(401) on any failure.
    """
    try:
        decoded = firebase_auth.verify_id_token(id_token)
    except firebase_auth.InvalidIdTokenError as e:
        logger.warning("Invalid Google token: %s", e)
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid Google token")
    except firebase_auth.ExpiredIdTokenError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Google token expired")
    except firebase_exceptions.FirebaseError as e:
        logger.critical("Firebase service error during Google sign-in: %s", type(e).__name__, exc_info=True)
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Authentication service unavailable")
    except Exception as e:
        logger.warning("Firebase token verification failed: %s", e)
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Google authentication failed")

    if decoded.get("firebase", {}).get("sign_in_provider") != "google.com":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Not a Google sign-in token")

    return decoded

from firebase_admin import messaging

def send_push_to_tokens(
    tokens: list[str], title: str, body: str, data: dict | None = None
) -> list[str]:
    """
    Send a push notification to one or more FCM tokens.
    Returns the subset of tokens that are dead/unregistered, so the
    caller can clean them out of the DB.
    """
    invalid_tokens: list[str] = []
    for token in tokens:
        message = messaging.Message(
            notification=messaging.Notification(title=title, body=body),
            data={k: str(v) for k, v in (data or {}).items()},
            token=token,
        )
        try:
            messaging.send(message)
        except messaging.UnregisteredError:
            invalid_tokens.append(token)
        except Exception as e:
            logger.warning("Failed to send push to a device token: %s", e)
            logger.warning("Traceback: %s", traceback.format_exc())
    return invalid_tokens



