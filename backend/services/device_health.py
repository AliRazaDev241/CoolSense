from datetime import datetime, timedelta
from sqlalchemy.orm import Session
from core.logger import get_logger
from models import Device, User, Role
from services import notifications as notifications_service
from services.analytics import _get_period_energy_by_device, get_daily_consumption_totals

logger = get_logger("app")

# --- Device-count thresholds ---
# Below this percentage online, the fleet is considered "abnormal".
ONLINE_PERCENTAGE_THRESHOLD = 50.0
MIN_FLEET_SIZE_TO_EVALUATE = 5
STALE_DEVICE_THRESHOLD = timedelta(minutes=3)

# --- Energy-usage thresholds ---
# Last hour's usage vs. the 7-day average hourly baseline.
ENERGY_SPIKE_MULTIPLIER = 2.0    # last hour > 2x baseline -> spike
ENERGY_DROP_MULTIPLIER = 0.1     # last hour < 10% of baseline -> unusually low
MIN_BASELINE_HOURLY_KWH = 0.5

_state = {
    "device_count_alerted": False,
    "energy_spike_alerted": False,
    "energy_drop_alerted": False,
}


def _get_admin_users(db: Session) -> list[User]:
    admin_role = db.query(Role).filter(Role.role_name == "admin").first()
    if not admin_role:
        return []
    return db.query(User).filter(User.global_role_id == admin_role.id).all()


def _notify_admins(title: str, message: str, db: Session) -> None:
    for admin in _get_admin_users(db):
        preferences = notifications_service.get_preferences(admin, db)
        if not preferences.get("device_health_alerts", True):
            continue
        notifications_service.create_notification(
            user_id=admin.id,
            notification_type="device_health_alerts",
            title=title,
            message=message,
            db=db,
        )


def _check_device_count(db: Session, total_devices: int, online_devices: int) -> None:
    if total_devices < MIN_FLEET_SIZE_TO_EVALUATE:
        return

    online_percentage = (online_devices / total_devices) * 100
    is_abnormal = online_percentage < ONLINE_PERCENTAGE_THRESHOLD

    if is_abnormal and not _state["device_count_alerted"]:
        _state["device_count_alerted"] = True
        message = (
            f"Only {online_devices}/{total_devices} devices online "
            f"({online_percentage:.0f}%) — significantly below normal."
        )
        _notify_admins("Device fleet health warning", message, db)
        logger.warning(f"Device health alert sent: {message}")

    elif not is_abnormal and _state["device_count_alerted"]:
        _state["device_count_alerted"] = False
        message = (
            f"Device fleet back to normal: {online_devices}/{total_devices} "
            f"online ({online_percentage:.0f}%)."
        )
        _notify_admins("Device fleet health recovered", message, db)
        logger.info(f"Device health recovered: {message}")


def _check_energy_usage(db: Session, online_devices: int) -> None:
    now = datetime.utcnow()
    last_hour_energy = _get_period_energy_by_device(db, now - timedelta(hours=1), now)

    # Baseline: average hourly energy over the last 7 days.
    daily_totals = get_daily_consumption_totals(db, days=7)
    if not daily_totals:
        return
    baseline_hourly = sum(d["consumption"] for d in daily_totals) / (7 * 24)

    if baseline_hourly < MIN_BASELINE_HOURLY_KWH:
        return  # not enough signal yet to judge "abnormal" meaningfully

    # --- Spike ---
    is_spike = last_hour_energy > baseline_hourly * ENERGY_SPIKE_MULTIPLIER
    if is_spike and not _state["energy_spike_alerted"]:
        _state["energy_spike_alerted"] = True
        message = (
            f"Fleet energy usage spiked to {last_hour_energy:.1f} kWh in the last "
            f"hour, vs a typical {baseline_hourly:.1f} kWh — possible stuck device."
        )
        _notify_admins("Unusual energy usage spike", message, db)
        logger.warning(f"Energy spike alert sent: {message}")
    elif not is_spike and _state["energy_spike_alerted"]:
        _state["energy_spike_alerted"] = False
        _notify_admins(
            "Energy usage back to normal",
            f"Fleet energy usage is back to typical levels ({last_hour_energy:.1f} kWh in the last hour).",
            db,
        )

    # --- Unusually low (only meaningful if devices are actually online) ---
    is_drop = online_devices > 0 and last_hour_energy < baseline_hourly * ENERGY_DROP_MULTIPLIER
    if is_drop and not _state["energy_drop_alerted"]:
        _state["energy_drop_alerted"] = True
        message = (
            f"Fleet energy usage is unusually low ({last_hour_energy:.1f} kWh in the "
            f"last hour, vs a typical {baseline_hourly:.1f} kWh) despite {online_devices} "
            f"device(s) online — possible sensor or metering fault."
        )
        _notify_admins("Unusual energy usage drop", message, db)
        logger.warning(f"Energy drop alert sent: {message}")
    elif not is_drop and _state["energy_drop_alerted"]:
        _state["energy_drop_alerted"] = False
        _notify_admins(
            "Energy usage back to normal",
            f"Fleet energy usage is back to typical levels ({last_hour_energy:.1f} kWh in the last hour).",
            db,
        )
def mark_stale_devices_offline(db: Session) -> int:
    cutoff = datetime.utcnow() - STALE_DEVICE_THRESHOLD

    stale_devices = (
        db.query(Device)
        .filter(
            Device.is_online == True,
            (Device.last_seen_at == None) | (Device.last_seen_at < cutoff),
        )
        .all()
    )

    for device in stale_devices:
        device.is_online = False

    if stale_devices:
        db.commit()
        logger.info(f"Marked {len(stale_devices)} stale device(s) offline")

    return len(stale_devices)

def check_device_health(db: Session) -> None:
    """Call this periodically (see core/scheduler.py), or on-demand via
    POST /device-health/check-now. Runs the actual alert logic — use
    get_current_status() instead if you just want the numbers without
    triggering anything."""
    total_devices = db.query(Device).count()
    online_devices = db.query(Device).filter(Device.is_online == True).count()

    _check_device_count(db, total_devices, online_devices)
    _check_energy_usage(db, online_devices)


def get_current_status(db: Session) -> dict:
    """
    Read-only snapshot of the same numbers the health check evaluates —
    for GET /device-health/status. Never triggers a notification or
    touches alert state; purely for admin visibility / manual inspection.
    """
    total_devices = db.query(Device).count()
    online_devices = db.query(Device).filter(Device.is_online == True).count()
    online_percentage = (online_devices / total_devices * 100) if total_devices else 0.0

    now = datetime.utcnow()
    last_hour_energy = _get_period_energy_by_device(db, now - timedelta(hours=1), now)

    daily_totals = get_daily_consumption_totals(db, days=7)
    baseline_hourly = (
        sum(d["consumption"] for d in daily_totals) / (7 * 24) if daily_totals else 0.0
    )

    return {
        "total_devices": total_devices,
        "online_devices": online_devices,
        "online_percentage": round(online_percentage, 1),
        "last_hour_energy_kwh": round(last_hour_energy, 2),
        "baseline_hourly_kwh": round(baseline_hourly, 2),
        "currently_alerted": dict(_state),
    }