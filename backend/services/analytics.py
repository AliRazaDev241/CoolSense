"""Admin-facing device and user analytics (not building-scoped)"""
from datetime import datetime, date, timedelta
from calendar import month_abbr
from sqlalchemy import func
from sqlalchemy.orm import Session
from models import Device, SensorReading, User


def get_device_analytics(db: Session, days: int = 30) -> dict:
    """
    Total devices, online devices, today's energy usage,
    average daily consumption, peak day, and lowest day.
    """
    # 1. Total devices (from devices table)
    total_devices = db.query(Device).count()

    # 2. Online devices (from devices table, check is_online flag)
    online_devices = db.query(Device).filter(Device.is_online == True).count()

    # 3. Today's energy usage (per device, max - min)
    today_start = datetime.combine(date.today(), datetime.min.time())
    device_ids = db.query(SensorReading.device_id).distinct().filter(
        SensorReading.timestamp >= today_start
    ).all()
    
    today_energy = 0.0
    for (device_id,) in device_ids:
        first = db.query(SensorReading.energy_usage).filter(
            SensorReading.device_id == device_id,
            SensorReading.timestamp >= today_start
        ).order_by(SensorReading.timestamp.asc()).first()
        
        last = db.query(SensorReading.energy_usage).filter(
            SensorReading.device_id == device_id,
            SensorReading.timestamp >= today_start
        ).order_by(SensorReading.timestamp.desc()).first()
        
        if first and last and first[0] is not None and last[0] is not None:
            # Convert Decimal to float before subtraction
            today_energy += float(last[0]) - float(first[0])

    # 4. Average daily consumption (last 30 days)
    avg_data = get_average_daily_consumption(db, days)
    
    # 5. Peak usage day (last 30 days)
    peak_day = get_peak_usage_day(db, days)
    
    # 6. Lowest usage day (last 30 days)
    lowest_day = get_lowest_usage_day(db, days)

    return {
        "total_devices": total_devices,
        "online_devices": online_devices,
        "today_energy_usage": round(today_energy, 2),
        "average_daily_consumption": avg_data["average_daily"],
        "peak_usage_day": peak_day,
        "lowest_usage_day": lowest_day,
        "days_analyzed": avg_data["days_analyzed"]
    }


def get_average_daily_consumption(db: Session, days: int = 30) -> dict:
    """Calculate average daily energy consumption over the last N days."""
    end_date = datetime.now()
    start_date = end_date - timedelta(days=days)
    
    # Get all days with readings
    days_with_readings = db.query(
        func.date(SensorReading.timestamp).label('day')
    ).filter(
        SensorReading.timestamp >= start_date,
        SensorReading.timestamp <= end_date
    ).distinct().all()
    
    day_consumptions = []
    
    for (day,) in days_with_readings:
        readings = db.query(
            func.min(SensorReading.energy_usage).label('min_energy'),
            func.max(SensorReading.energy_usage).label('max_energy'),
            SensorReading.device_id
        ).filter(
            func.date(SensorReading.timestamp) == day
        ).group_by(SensorReading.device_id).all()
        
        total_day_consumption = 0.0
        for min_energy, max_energy, _ in readings:
            if min_energy is not None and max_energy is not None:
                # Convert Decimal to float
                total_day_consumption += float(max_energy) - float(min_energy)
        
        day_consumptions.append(total_day_consumption)
    
    if not day_consumptions:
        return {"average_daily": 0.0, "days_analyzed": 0, "total_consumption": 0.0}
    
    total = sum(day_consumptions)
    avg = total / len(day_consumptions)
    
    return {
        "average_daily": round(avg, 2),
        "days_analyzed": len(day_consumptions),
        "total_consumption": round(total, 2)
    }


def get_peak_usage_day(db: Session, days: int = 30) -> dict:
    """Find the day with the highest energy consumption."""
    end_date = datetime.now()
    start_date = end_date - timedelta(days=days)
    
    days_with_readings = db.query(
        func.date(SensorReading.timestamp).label('day')
    ).filter(
        SensorReading.timestamp >= start_date,
        SensorReading.timestamp <= end_date
    ).distinct().all()
    
    day_consumptions = []
    
    for (day,) in days_with_readings:
        readings = db.query(
            func.min(SensorReading.energy_usage).label('min_energy'),
            func.max(SensorReading.energy_usage).label('max_energy'),
            SensorReading.device_id
        ).filter(
            func.date(SensorReading.timestamp) == day
        ).group_by(SensorReading.device_id).all()
        
        total_day_consumption = 0.0
        for min_energy, max_energy, _ in readings:
            if min_energy is not None and max_energy is not None:
                # Convert Decimal to float
                total_day_consumption += float(max_energy) - float(min_energy)
        
        day_consumptions.append({
            "date": day.strftime("%Y-%m-%d"),
            "consumption": round(total_day_consumption, 2)
        })
    
    if not day_consumptions:
        return {"date": None, "consumption": 0.0}
    
    return max(day_consumptions, key=lambda x: x['consumption'])


def get_lowest_usage_day(db: Session, days: int = 30) -> dict:
    """Find the day with the lowest energy consumption."""
    end_date = datetime.now()
    start_date = end_date - timedelta(days=days)
    
    days_with_readings = db.query(
        func.date(SensorReading.timestamp).label('day')
    ).filter(
        SensorReading.timestamp >= start_date,
        SensorReading.timestamp <= end_date
    ).distinct().all()
    
    day_consumptions = []
    
    for (day,) in days_with_readings:
        readings = db.query(
            func.min(SensorReading.energy_usage).label('min_energy'),
            func.max(SensorReading.energy_usage).label('max_energy'),
            SensorReading.device_id
        ).filter(
            func.date(SensorReading.timestamp) == day
        ).group_by(SensorReading.device_id).all()
        
        total_day_consumption = 0.0
        for min_energy, max_energy, _ in readings:
            if min_energy is not None and max_energy is not None:
                # Convert Decimal to float
                total_day_consumption += float(max_energy) - float(min_energy)
        
        day_consumptions.append({
            "date": day.strftime("%Y-%m-%d"),
            "consumption": round(total_day_consumption, 2)
        })
    
    if not day_consumptions:
        return {"date": None, "consumption": 0.0}
    
    return min(day_consumptions, key=lambda x: x['consumption'])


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