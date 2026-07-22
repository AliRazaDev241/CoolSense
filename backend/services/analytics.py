"""Admin-facing device and user analytics (not building-scoped)"""
from datetime import datetime, date
from calendar import month_abbr
from sqlalchemy import func
from sqlalchemy.orm import Session
from models import AC, ACSettings, SensorReading, User


def get_device_analytics(db: Session) -> dict:
    """Total devices, online devices, and today's summed energy usage across all devices"""
    total_devices = db.query(AC).count()

    online_devices = (
        db.query(AC)
        .join(ACSettings, ACSettings.ac_id == AC.id)
        .filter(ACSettings.is_power_on == True)
        .count()
    )

    today_start = datetime.combine(date.today(), datetime.min.time())
    today_energy = (
        db.query(func.sum(SensorReading.energy_usage))
        .filter(SensorReading.timestamp >= today_start)
        .scalar()
    )

    return {
        "total_devices": total_devices,
        "online_devices": online_devices,
        "today_energy_usage": float(today_energy) if today_energy is not None else 0.0,
    }


def get_user_growth(db: Session, months: int = 7) -> dict:
    """New user signups per month, for the last `months` months"""
    today = date.today()
    month_starts = []
    for i in range(months - 1, -1, -1):
        year = today.year
        month = today.month - i
        while month <= 0:
            month += 12
            year -= 1
        month_starts.append(date(year, month, 1))

    counts = []
    for start in month_starts:
        if start.month == 12:
            end = date(start.year + 1, 1, 1)
        else:
            end = date(start.year, start.month + 1, 1)

        count = (
            db.query(User)
            .filter(User.created_at >= start, User.created_at < end)
            .count()
        )
        counts.append({"label": month_abbr[start.month], "count": count})

    growth_percentage = None
    if len(counts) >= 2 and counts[-2]["count"] > 0:
        growth_percentage = round(
            ((counts[-1]["count"] - counts[-2]["count"]) / counts[-2]["count"]) * 100, 1
        )

    return {"points": counts, "growth_percentage": growth_percentage}