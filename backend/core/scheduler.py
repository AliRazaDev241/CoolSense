from apscheduler.schedulers.asyncio import AsyncIOScheduler
from core.db import SESSION_LOCAL
from core.logger import get_logger
from services.device_health import check_device_health, mark_stale_devices_offline

logger = get_logger("app")
scheduler = AsyncIOScheduler()


def _run_mark_stale_devices() -> None:
    db = SESSION_LOCAL()
    try:
        mark_stale_devices_offline(db)
    except Exception as e:
        logger.error(f"Stale device marking failed: {e}")
    finally:
        db.close()


def _run_device_health_check() -> None:
    # Scheduled jobs run outside any request, so there's no FastAPI
    # `Depends(get_db)` to lean on — open and close a session manually.
    db = SESSION_LOCAL()
    try:
        check_device_health(db)
    except Exception as e:
        logger.error(f"Device health check failed: {e}")
    finally:
        db.close()


def start_scheduler() -> None:
    scheduler.add_job(
        _run_mark_stale_devices,
        "interval",
        minutes=5,
        id="mark_stale_devices",
        replace_existing=True,
    )
    scheduler.add_job(
        _run_device_health_check,
        "interval",
        hours=1,
        id="device_health_check",
        replace_existing=True,
    )
    scheduler.start()
    logger.info(
        "Scheduler started: stale-device marking every 5 min, "
        "device health check every hour"
    )


def stop_scheduler() -> None:
    scheduler.shutdown()