# """Admin-facing device and user analytics (not building-scoped)"""
# from datetime import datetime, date, timedelta
# from calendar import month_abbr
# from sqlalchemy import func
# from sqlalchemy.orm import Session
# from models import Device, SensorReading, User


# def _get_period_energy_by_device(db: Session, start: datetime, end: datetime) -> float:
#     """
#     Sum, across all devices, of (latest cumulative energy reading in [start, end)
#     minus earliest cumulative energy reading in [start, end)) — i.e. actual kWh
#     consumed by all devices during this period.
#     """
#     device_ids = [
#         row.device_id
#         for row in db.query(SensorReading.device_id)
#         .distinct()
#         .filter(SensorReading.timestamp >= start, SensorReading.timestamp < end)
#         .all()
#     ]

#     total = 0.0
#     for device_id in device_ids:
#         first = (
#             db.query(SensorReading.energy_usage)
#             .filter(
#                 SensorReading.device_id == device_id,
#                 SensorReading.timestamp >= start,
#                 SensorReading.timestamp < end,
#             )
#             .order_by(SensorReading.timestamp.asc())
#             .first()
#         )
#         last = (
#             db.query(SensorReading.energy_usage)
#             .filter(
#                 SensorReading.device_id == device_id,
#                 SensorReading.timestamp >= start,
#                 SensorReading.timestamp < end,
#             )
#             .order_by(SensorReading.timestamp.desc())
#             .first()
#         )
#         if first and last and first[0] is not None and last[0] is not None:
#             delta = float(last[0]) - float(first[0])
#             if delta > 0:  # guard against a meter reset mid-period producing a negative delta
#                 total += delta

#     return total


# def get_device_analytics(db: Session) -> dict:
#     """Total devices, online devices, and today's energy usage across all devices"""
#     total_devices = db.query(Device).count()
#     online_devices = db.query(Device).filter(Device.is_online == True).count()

#     today_start = datetime.combine(date.today(), datetime.min.time())
#     today_end = today_start + timedelta(days=1)
#     today_energy = _get_period_energy_by_device(db, today_start, today_end)

#     return {
#         "total_devices": total_devices,
#         "online_devices": online_devices,
#         "today_energy_usage": round(today_energy, 2),
#     }


# def get_daily_consumption_totals(db: Session, days: int) -> list[dict]:
#     """Per-calendar-day energy totals (summed across devices) for the last `days` days"""
#     end_date = datetime.combine(date.today() + timedelta(days=1), datetime.min.time())
#     start_date = end_date - timedelta(days=days)

#     results = []
#     current_day = start_date
#     while current_day < end_date:
#         next_day = current_day + timedelta(days=1)
#         consumption = _get_period_energy_by_device(db, current_day, next_day)
#         results.append({"date": current_day.strftime("%Y-%m-%d"), "consumption": round(consumption, 2)})
#         current_day = next_day

#     return results


# def get_weekly_energy_breakdown(db: Session) -> dict:
#     """Per-day totals for the last 7 days, plus average/peak/lowest for the week"""
#     daily_totals = get_daily_consumption_totals(db, days=7)

#     if not daily_totals:
#         return {
#             "daily_breakdown": [],
#             "average_daily_consumption": 0.0,
#             "peak_usage_day": None,
#             "lowest_usage_day": None,
#         }

#     total = sum(d["consumption"] for d in daily_totals)
#     average = total / len(daily_totals)
#     peak = max(daily_totals, key=lambda d: d["consumption"])
#     lowest = min(daily_totals, key=lambda d: d["consumption"])

#     return {
#         "daily_breakdown": daily_totals,
#         "average_daily_consumption": round(average, 2),
#         "peak_usage_day": peak,
#         "lowest_usage_day": lowest,
#     }


# def get_user_growth(db: Session, months: int = 7) -> dict:
#     """New user signups per month, for the last `months` months"""
#     today = date.today()
#     month_starts = []
#     for i in range(months - 1, -1, -1):
#         year = today.year
#         month = today.month - i
#         while month <= 0:
#             month += 12
#             year -= 1
#         month_starts.append(date(year, month, 1))

#     counts = []
#     for start in month_starts:
#         if start.month == 12:
#             end = date(start.year + 1, 1, 1)
#         else:
#             end = date(start.year, start.month + 1, 1)

#         count = (
#             db.query(User)
#             .filter(User.created_at >= start, User.created_at < end)
#             .count()
#         )
#         counts.append({"label": month_abbr[start.month], "count": count})

#     growth_percentage = None
#     if len(counts) >= 2 and counts[-2]["count"] > 0:
#         growth_percentage = round(
#             ((counts[-1]["count"] - counts[-2]["count"]) / counts[-2]["count"]) * 100, 1
#         )

#     return {"points": counts, "growth_percentage": growth_percentage}


"""Admin-facing device and user analytics (not building-scoped)"""
from datetime import datetime, date, timedelta
from calendar import month_abbr
from sqlalchemy import func
from sqlalchemy.orm import Session
from models import Device, SensorReading, User


def _get_period_energy_by_device(db: Session, start: datetime, end: datetime) -> float:
    """
    Sum, across all devices, of (latest cumulative energy reading in [start, end)
    minus earliest cumulative energy reading in [start, end)) — i.e. actual kWh
    consumed by all devices during this period.

    Previously this ran 2 queries PER DEVICE (first + last reading) in a Python
    loop — an N+1 pattern. get_daily_consumption_totals calls this once per day
    for 7 days, so the weekly endpoint was running `7 * devices * 2` queries,
    which is what caused the request to time out. This version uses a single
    windowed query to get every device's first/last reading in the period at
    once — 2 queries total, regardless of device count.
    """
    ranked = (
        db.query(
            SensorReading.device_id,
            SensorReading.energy_usage,
            func.row_number()
            .over(
                partition_by=SensorReading.device_id,
                order_by=SensorReading.timestamp.asc(),
            )
            .label("rn_first"),
            func.row_number()
            .over(
                partition_by=SensorReading.device_id,
                order_by=SensorReading.timestamp.desc(),
            )
            .label("rn_last"),
        )
        .filter(SensorReading.timestamp >= start, SensorReading.timestamp < end)
        .subquery()
    )

    first_rows = (
        db.query(ranked.c.device_id, ranked.c.energy_usage)
        .filter(ranked.c.rn_first == 1)
        .all()
    )
    last_rows = (
        db.query(ranked.c.device_id, ranked.c.energy_usage)
        .filter(ranked.c.rn_last == 1)
        .all()
    )

    first_by_device = {row.device_id: row.energy_usage for row in first_rows}
    last_by_device = {row.device_id: row.energy_usage for row in last_rows}

    total = 0.0
    for device_id, last_val in last_by_device.items():
        first_val = first_by_device.get(device_id)
        if first_val is not None and last_val is not None:
            delta = float(last_val) - float(first_val)
            if delta > 0:  # guard against a meter reset mid-period producing a negative delta
                total += delta

    return total


def get_device_analytics(db: Session) -> dict:
    """Total devices, online devices, and today's energy usage across all devices"""
    total_devices = db.query(Device).count()
    online_devices = db.query(Device).filter(Device.is_online == True).count()

    today_start = datetime.combine(date.today(), datetime.min.time())
    today_end = today_start + timedelta(days=1)
    today_energy = _get_period_energy_by_device(db, today_start, today_end)

    return {
        "total_devices": total_devices,
        "online_devices": online_devices,
        "today_energy_usage": round(today_energy, 2),
    }


def get_daily_consumption_totals(db: Session, days: int) -> list[dict]:
    """Per-calendar-day energy totals (summed across devices) for the last `days` days"""
    end_date = datetime.combine(date.today() + timedelta(days=1), datetime.min.time())
    start_date = end_date - timedelta(days=days)

    results = []
    current_day = start_date
    while current_day < end_date:
        next_day = current_day + timedelta(days=1)
        consumption = _get_period_energy_by_device(db, current_day, next_day)
        results.append({"date": current_day.strftime("%Y-%m-%d"), "consumption": round(consumption, 2)})
        current_day = next_day

    return results


def get_weekly_energy_breakdown(db: Session) -> dict:
    """Per-day totals for the last 7 days, plus average/peak/lowest for the week"""
    daily_totals = get_daily_consumption_totals(db, days=7)

    if not daily_totals:
        return {
            "daily_breakdown": [],
            "average_daily_consumption": 0.0,
            "peak_usage_day": None,
            "lowest_usage_day": None,
        }

    total = sum(d["consumption"] for d in daily_totals)
    average = total / len(daily_totals)
    peak = max(daily_totals, key=lambda d: d["consumption"])
    lowest = min(daily_totals, key=lambda d: d["consumption"])

    return {
        "daily_breakdown": daily_totals,
        "average_daily_consumption": round(average, 2),
        "peak_usage_day": peak,
        "lowest_usage_day": lowest,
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