"""Stats services - aggregation logic for the building stats/reports page"""
from datetime import datetime, timedelta
from typing import List, Tuple
from sqlalchemy import func, and_
from sqlalchemy.orm import Session
import models


def get_available_filters(building_id: int, db: Session) -> List[str]:
    ac_ids = _get_building_ac_ids(building_id, db)
    if not ac_ids:
        return []

    now = datetime.utcnow()
    filters = []
    for label in ("1D", "7D", "30D"):
        start, end = _get_window(label, now)
        has_data = (
            db.query(models.SensorReading.id)
            .join(models.Device, models.SensorReading.device_id == models.Device.id)
            .filter(
                models.Device.ac_id.in_(ac_ids),
                models.SensorReading.timestamp >= start,
                models.SensorReading.timestamp <= end,
            )
            .first()
            is not None
        )
        if has_data:
            filters.append(label)
    return filters

def _get_building_ac_ids(building_id: int, db: Session) -> List[int]:
    rows = (
        db.query(models.AC.id)
        .join(models.Floor, models.AC.floor_id == models.Floor.id)
        .filter(models.Floor.building_id == building_id)
        .all()
    )
    return [r.id for r in rows]


def _get_window(filter: str, now: datetime) -> Tuple[datetime, datetime]:
    days = {"1D": 1, "7D": 7, "30D": 30}[filter]
    return now - timedelta(days=days), now


def get_summary(building_id: int, filter: str, db: Session) -> dict:
    ac_ids = _get_building_ac_ids(building_id, db)
    now = datetime.utcnow()
    start, end = _get_window(filter, now)

    total_power_usage = (
        db.query(func.sum(models.SensorReading.power_usage))
        .join(models.Device, models.SensorReading.device_id == models.Device.id)
        .filter(
            models.Device.ac_id.in_(ac_ids),
            models.SensorReading.timestamp >= start,
            models.SensorReading.timestamp <= end,
        )
        .scalar()
    ) or 0.0

    total_ac_count = len(ac_ids)

    if ac_ids:
        latest_subq = (
            db.query(
                models.ACSettings.ac_id,
                func.max(models.ACSettings.changed_at).label("max_changed"),
            )
            .filter(models.ACSettings.ac_id.in_(ac_ids))
            .group_by(models.ACSettings.ac_id)
            .subquery()
        )
        active_ac_count = (
            db.query(func.count(models.ACSettings.id))
            .join(
                latest_subq,
                and_(
                    models.ACSettings.ac_id == latest_subq.c.ac_id,
                    models.ACSettings.changed_at == latest_subq.c.max_changed,
                ),
            )
            .filter(models.ACSettings.is_power_on == True)
            .scalar()
        ) or 0
    else:
        active_ac_count = 0

    return {
        "total_power_usage": float(total_power_usage),
        "active_ac_count": active_ac_count,
        "total_ac_count": total_ac_count,
    }


def _get_trend_buckets(filter: str, end: datetime) -> List[Tuple[datetime, datetime, str]]:
    buckets = []
    if filter == "1D":
        start = end - timedelta(days=1)
        for i in range(24):
            b_start = start + timedelta(hours=i)
            buckets.append((b_start, b_start + timedelta(hours=1), b_start.strftime("%H:00")))
    elif filter == "7D":
        start = end - timedelta(days=7)
        for i in range(7):
            b_start = start + timedelta(days=i)
            buckets.append((b_start, b_start + timedelta(days=1), b_start.strftime("%a")))
    else:  # 30D
        start = end - timedelta(days=30)
        offsets = [0, 7, 14, 21, 30]
        for i in range(4):
            b_start = start + timedelta(days=offsets[i])
            b_end = start + timedelta(days=offsets[i + 1])
            buckets.append((b_start, b_end, f"Week {i + 1}"))
    return buckets


def get_trend(building_id: int, filter: str, db: Session) -> List[dict]:
    ac_ids = _get_building_ac_ids(building_id, db)
    now = datetime.utcnow()
    buckets = _get_trend_buckets(filter, now)
    overall_start = buckets[0][0]

    readings = (
        db.query(models.SensorReading.timestamp, models.SensorReading.power_usage)
        .join(models.Device, models.SensorReading.device_id == models.Device.id)
        .filter(
            models.Device.ac_id.in_(ac_ids),
            models.SensorReading.timestamp >= overall_start,
            models.SensorReading.timestamp < now,
        )
        .all()
    )

    points = []
    for b_start, b_end, label in buckets:
        value = sum(
            float(r.power_usage) for r in readings
            if r.power_usage is not None and b_start <= r.timestamp < b_end
        )
        points.append({"label": label, "value": value})
    return points


def get_by_floor(building_id: int, filter: str, db: Session) -> dict:
    now = datetime.utcnow()
    start, end = _get_window(filter, now)

    rows = (
        db.query(models.Floor.floor_name, func.sum(models.SensorReading.power_usage).label("total"))
        .join(models.AC, models.AC.floor_id == models.Floor.id)
        .join(models.Device, models.Device.ac_id == models.AC.id)
        .join(models.SensorReading, models.SensorReading.device_id == models.Device.id)
        .filter(
            models.Floor.building_id == building_id,
            models.SensorReading.timestamp >= start,
            models.SensorReading.timestamp <= end,
        )
        .group_by(models.Floor.floor_name)
        .all()
    )

    totals = {r.floor_name: float(r.total or 0) for r in rows}
    grand_total = sum(totals.values())

    return {
        name: {
            "value": val,
            "percentage": round((val / grand_total * 100), 2) if grand_total > 0 else 0.0,
        }
        for name, val in totals.items()
    }


def get_by_hour(building_id: int, filter: str, db: Session) -> List[dict]:
    ac_ids = _get_building_ac_ids(building_id, db)
    now = datetime.utcnow()
    start, end = _get_window(filter, now)

    readings = (
        db.query(models.SensorReading.timestamp, models.SensorReading.power_usage)
        .join(models.Device, models.SensorReading.device_id == models.Device.id)
        .filter(
            models.Device.ac_id.in_(ac_ids),
            models.SensorReading.timestamp >= start,
            models.SensorReading.timestamp <= end,
        )
        .all()
    )

    hour_sums = {h: 0.0 for h in range(24)}
    hour_counts = {h: 0 for h in range(24)}
    for r in readings:
        if r.power_usage is None:
            continue
        h = r.timestamp.hour
        hour_sums[h] += float(r.power_usage)
        hour_counts[h] += 1

    avgs = {h: (hour_sums[h] / hour_counts[h] if hour_counts[h] > 0 else 0.0) for h in range(24)}
    max_val = max(avgs.values()) if avgs else 0.0

    return [
        {
            "hour": h,
            "value": avgs[h],
            "intensity": round(avgs[h] / max_val, 3) if max_val > 0 else 0.0,
        }
        for h in range(24)
    ]


def _get_comparison_periods(filter: str, now: datetime) -> List[Tuple[str, datetime, datetime, datetime, datetime]]:
    periods = []
    if filter == "1D":
        cur_day_start = now - timedelta(days=1)
        prev_day_start = now - timedelta(days=2)
        parts = [("Morning", 0, 6), ("Afternoon", 6, 12), ("Evening", 12, 18), ("Night", 18, 24)]
        for label, h_start, h_end in parts:
            periods.append((
                label,
                cur_day_start + timedelta(hours=h_start), cur_day_start + timedelta(hours=h_end),
                prev_day_start + timedelta(hours=h_start), prev_day_start + timedelta(hours=h_end),
            ))
    elif filter == "7D":
        cur_start = now - timedelta(days=7)
        prev_start = now - timedelta(days=14)
        days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        for i in range(7):
            periods.append((
                days[i],
                cur_start + timedelta(days=i), cur_start + timedelta(days=i + 1),
                prev_start + timedelta(days=i), prev_start + timedelta(days=i + 1),
            ))
    else:  # 30D
        cur_start = now - timedelta(days=30)
        prev_start = now - timedelta(days=60)
        offsets = [0, 7, 14, 21, 30]
        for i in range(4):
            periods.append((
                f"Week {i + 1}",
                cur_start + timedelta(days=offsets[i]), cur_start + timedelta(days=offsets[i + 1]),
                prev_start + timedelta(days=offsets[i]), prev_start + timedelta(days=offsets[i + 1]),
            ))
    return periods


def get_comparison(building_id: int, filter: str, db: Session) -> List[dict]:
    ac_ids = _get_building_ac_ids(building_id, db)
    now = datetime.utcnow()
    periods = _get_comparison_periods(filter, now)
    overall_start = min(p[3] for p in periods)

    readings = (
        db.query(models.SensorReading.timestamp, models.SensorReading.power_usage)
        .join(models.Device, models.SensorReading.device_id == models.Device.id)
        .filter(
            models.Device.ac_id.in_(ac_ids),
            models.SensorReading.timestamp >= overall_start,
            models.SensorReading.timestamp <= now,
        )
        .all()
    )

    result = []
    for label, cur_start, cur_end, prev_start, prev_end in periods:
        current = sum(
            float(r.power_usage) for r in readings
            if r.power_usage is not None and cur_start <= r.timestamp < cur_end
        )
        previous = sum(
            float(r.power_usage) for r in readings
            if r.power_usage is not None and prev_start <= r.timestamp < prev_end
        )
        result.append({"label": label, "current": current, "previous": previous})
    return result
