"""Sensor reading services - fetch latest reading for display"""
from sqlalchemy.orm import Session
from fastapi import HTTPException, status
from typing import List
from models import SensorReading, Device


def get_latest_reading(ac_id: int, db: Session) -> SensorReading:
    """Fetch the most recent sensor_readings row for ac_id.
    Raises 404 if the AC has never reported a reading yet."""
    reading = (
        db.query(SensorReading)
        .join(Device, SensorReading.device_id == Device.id)
        .filter(Device.ac_id == ac_id)
        .order_by(SensorReading.timestamp.desc())
        .first()
    )
    if not reading:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No sensor readings found for this AC yet",
        )
    return reading

def get_sensor_readings_aggregate(ac_ids: List[int], db: Session) -> dict:
    """Fetch the latest reading per ac_id and aggregate across the group.
    ACs that have never reported a reading are skipped; 404s only if none have."""
    readings = []
    for ac_id in ac_ids:
        reading = (
            db.query(SensorReading)
            .join(Device, SensorReading.device_id == Device.id)
            .filter(Device.ac_id == ac_id)
            .order_by(SensorReading.timestamp.desc())
            .first()
        )
        if reading:
            readings.append(reading)

    if not readings:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="None of the selected ACs have reported a sensor reading yet",
        )

    def avg(field):
        values = [getattr(r, field) for r in readings if getattr(r, field) is not None]
        return sum(values) / len(values) if values else None

    def total(field):
        values = [getattr(r, field) for r in readings if getattr(r, field) is not None]
        return sum(values) if values else None

    power_values = {r.hardware_power_on for r in readings if r.hardware_power_on is not None}
    is_mixed = len(power_values) > 1
    power_agg = {"value": None if is_mixed else (power_values.pop() if power_values else None), "is_mixed": is_mixed}

    return {
        "surrounding_temperature": avg("surrounding_temperature"),
    
        "room_humidity": avg("room_humidity"),
        "power_usage": total("power_usage"),
        "current_consumption": total("current_consumption"),
        "voltage": avg("voltage"),
        "hardware_power_on": power_agg,
        "ac_count": len(readings),
        "timestamp": min(r.timestamp for r in readings),
    }