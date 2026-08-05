import secrets
from datetime import datetime, timedelta


reset_tokens = {}


def create_reset_token(user_id: int):
    token = secrets.token_urlsafe(32)

    reset_tokens[token] = {
        "user_id": user_id,
        "expires": datetime.utcnow() + timedelta(minutes=15)
    }

    return token


def verify_reset_token(token: str):
    data = reset_tokens.get(token)

    if not data:
        return None

    if datetime.utcnow() > data["expires"]:
        del reset_tokens[token]
        return None

    return data["user_id"]


def delete_reset_token(token: str):
    reset_tokens.pop(token, None)