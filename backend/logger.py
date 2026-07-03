"""Logging configuration for the CoolSense application."""
import logging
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

logging.basicConfig(
    level=logging.INFO,
    handlers=[app_handler, error_handler, stream_handler],
)

def _make_isolated_logger(name: str, filename: str) -> logging.Logger:
    handler = logging.FileHandler(log_dir / filename)
    handler.setFormatter(formatter)

    logger = logging.getLogger(name)
    logger.addHandler(handler)
    logger.addHandler(error_handler)
    logger.addHandler(stream_handler)
    logger.propagate = False  # stops it from ALSO landing in app.log
    return logger

device_logger = _make_isolated_logger("device", "device.log")
auth_logger = _make_isolated_logger("auth", "auth.log")
scheduler_logger = _make_isolated_logger("scheduler", "scheduler.log")


def get_logger(name: str):
    """Use 'app', 'device', 'auth', or 'scheduler' for dedicated files;
    anything else falls through to app.log."""
    return logging.getLogger(name)

app_logger = get_logger("app")
app_logger.info()