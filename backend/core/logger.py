"""Logging configuration for the CoolSense application."""
import logging
import time
from pathlib import Path

log_dir = Path(__file__).parent.parent / "logs"
log_dir.mkdir(exist_ok=True)

LOG_FORMAT = "%(asctime)s - %(levelname)s - %(name)s - %(message)s"
formatter = logging.Formatter(LOG_FORMAT)

# errors only, attached everywhere
error_handler = logging.FileHandler(log_dir / "error.log")
error_handler.setLevel(logging.ERROR)
error_handler.setFormatter(formatter)

# console output
stream_handler = logging.StreamHandler()
stream_handler.setFormatter(formatter)

# app handler: catches root logger only
app_handler = logging.FileHandler(log_dir / "app.log")
app_handler.setFormatter(formatter)

#to notify admin of critical errors
_last_error_notification_time = 0.0
ERROR_NOTIFICATION_COOLDOWN_SECONDS = 300
class AdminErrorNotifyHandler(logging.Handler):
    def emit(self, record: logging.LogRecord) -> None:
        global _last_error_notification_time
        try:
            now = time.time()
            if now - _last_error_notification_time < ERROR_NOTIFICATION_COOLDOWN_SECONDS:
                return
            _last_error_notification_time = now
            from core.db import SESSION_LOCAL
            from models import User, Role
            from services import notifications as notifications_service

            db = SESSION_LOCAL()
            try:
                admin_role = db.query(Role).filter(Role.role_name == "admin").first()
                if not admin_role:
                    return
                admins = db.query(User).filter(User.global_role_id == admin_role.id).all()
                if not admins:
                    return

                message = record.getMessage()
                if len(message) > 500:
                    message = message[:500] + "... [truncated]"

                for admin in admins:
                    prefs = notifications_service.get_preferences(admin, db)
                    if not prefs.get("error_alerts", True):
                        continue
                    notifications_service.create_notification(
                        user_id=admin.id,
                        notification_type="error_alerts",
                        title="Critical backend error",
                        message=message,
                        db=db,
                    )
            finally:
                db.close()
        except Exception:
            pass
admin_error_notify_handler = AdminErrorNotifyHandler()
admin_error_notify_handler.setLevel(logging.CRITICAL)
# force=True clears any handlers already attached to the root logger
# (e.g. by uvicorn, which configures its own logging before importing
# the app) and applies this config instead. Without force=True,
# basicConfig() silently no-ops if the root logger already has a
# handler — that's why this worked when running reset_db.py directly
# (nothing had configured logging yet) but not under uvicorn.
logging.basicConfig(
    level=logging.INFO,
    handlers=[app_handler, error_handler, stream_handler, admin_error_notify_handler],
    force=True,
)

# Silence noisy third-party libs that would otherwise flood app.log via root propagation
NOISY_LOGGERS = [
    "watchfiles",
    "watchfiles.main",
    "uvicorn.access",
    "sqlalchemy.engine",
    "sqlalchemy.pool",
    "python_multipart",
]
for noisy_name in NOISY_LOGGERS:
    logging.getLogger(noisy_name).setLevel(logging.WARNING)


def _make_isolated_logger(name: str, filename: str) -> logging.Logger:
    handler = logging.FileHandler(log_dir / filename)
    handler.setFormatter(formatter)
    logger = logging.getLogger(name)
    logger.addHandler(handler)
    logger.addHandler(error_handler)
    logger.addHandler(stream_handler)
    logger.addHandler(admin_error_notify_handler)
    logger.propagate = False
    return logger


device_logger = _make_isolated_logger("device", "device.log")
auth_logger = _make_isolated_logger("auth", "auth.log")
scheduler_logger = _make_isolated_logger("scheduler", "scheduler.log")


def get_logger(name: str):
    """Use 'app', 'device', 'auth', or 'scheduler' for dedicated files;
    anything else falls through to app.log."""
    return logging.getLogger(name)

class TruncatingFormatter(logging.Formatter):
    MAX_MESSAGE_LENGTH = 2000

    def format(self, record):
        formatted = super().format(record)
        if len(formatted) > self.MAX_MESSAGE_LENGTH:
            formatted = formatted[:self.MAX_MESSAGE_LENGTH] + "... [truncated]"
        return formatted

