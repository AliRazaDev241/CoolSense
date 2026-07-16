"""Schedule services - creation, listing, search, update, and removal of AC schedules"""
from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from models import Schedule, ScheduledAC, AC, Floor, User
from schema import ScheduleCreate, ScheduleUpdate

def _get_ac_ids_for_schedule(schedule_id: int, db: Session) -> List[int]:
    return [
        row.ac_id
        for row in db.query(ScheduledAC.ac_id).filter(ScheduledAC.schedule_id == schedule_id).all()
    ]

def list_schedules_by_building(building_id: int, db: Session, search: Optional[str] = None) -> List[dict]:
    """Return all schedules that apply to at least one AC in this building"""
    query = (
        db.query(Schedule)
        .join(ScheduledAC, ScheduledAC.schedule_id == Schedule.id)
        .join(AC, AC.id == ScheduledAC.ac_id)
        .join(Floor, Floor.id == AC.floor_id)
        .filter(Floor.building_id == building_id)
        .distinct()
    )
    if search:
        query = query.filter(Schedule.schedule_name.ilike(f"%{search}%"))

    schedules = query.all()
    return [
        {"schedule": s, "ac_ids": _get_ac_ids_for_schedule(s.id, db)}
        for s in schedules
    ]


def create_schedule(schedule_data: ScheduleCreate, current_user: User, db: Session) -> dict:
    """Create a schedule and link it to one or more ACs"""
    acs = db.query(AC).filter(AC.id.in_(schedule_data.ac_ids)).all()
    found_ids = {ac.id for ac in acs}
    missing_ids = set(schedule_data.ac_ids) - found_ids
    if missing_ids:
        raise HTTPException(status_code=404, detail=f"AC id(s) {sorted(missing_ids)} not found")

    try:
        new_schedule = Schedule(
            user_id=current_user.id,
            schedule_name=schedule_data.schedule_name,
            days_of_week=schedule_data.days_of_week,
            start_time=schedule_data.start_time,
            end_time=schedule_data.end_time,
            is_power_on=schedule_data.is_power_on,
            temperature=schedule_data.temperature,
            fan_speed=schedule_data.fan_speed,
            mode=schedule_data.mode,
            eco_mode=schedule_data.eco_mode,
            is_active=True,
        )
        db.add(new_schedule)
        db.flush()

        for ac_id in schedule_data.ac_ids:
            db.add(ScheduledAC(schedule_id=new_schedule.id, ac_id=ac_id))

        db.commit()
        db.refresh(new_schedule)
    except Exception:
        db.rollback()
        raise HTTPException(status_code=500, detail="Failed to create schedule")

    return {"schedule": new_schedule, "ac_ids": schedule_data.ac_ids}


def update_schedule(schedule_id: int, schedule_data: ScheduleUpdate, db: Session) -> dict:
    """Edit an existing schedule. If ac_ids is provided, replaces the AC linkage entirely"""
    schedule = db.query(Schedule).filter(Schedule.id == schedule_id).first()
    if not schedule:
        raise HTTPException(status_code=404, detail="Schedule not found")

    update_fields = schedule_data.model_dump(exclude_unset=True, exclude={"ac_ids"})

    new_start = update_fields.get("start_time", schedule.start_time)
    new_end = update_fields.get("end_time", schedule.end_time)
    if new_end <= new_start:
        raise HTTPException(status_code=422, detail="end_time must be after start_time")

    for field, value in update_fields.items():
        setattr(schedule, field, value)

    if schedule_data.ac_ids is not None:
        current_building_id = (
            db.query(Floor.building_id)
            .join(AC, AC.floor_id == Floor.id)
            .join(ScheduledAC, ScheduledAC.ac_id == AC.id)
            .filter(ScheduledAC.schedule_id == schedule_id)
            .first()
        )
        current_building_id = current_building_id[0] if current_building_id else None

        new_rows = (
            db.query(AC.id, Floor.building_id)
            .join(Floor, AC.floor_id == Floor.id)
            .filter(AC.id.in_(schedule_data.ac_ids))
            .all()
        )
        found_ids = {row.id for row in new_rows}
        missing_ids = set(schedule_data.ac_ids) - found_ids
        if missing_ids:
            raise HTTPException(status_code=404, detail=f"AC id(s) {sorted(missing_ids)} not found")

        new_building_ids = {row.building_id for row in new_rows}
        if len(new_building_ids) > 1 or (current_building_id and new_building_ids != {current_building_id}):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="All ac_ids must belong to the same building the schedule currently belongs to",
            )

        db.query(ScheduledAC).filter(ScheduledAC.schedule_id == schedule_id).delete()
        for ac_id in schedule_data.ac_ids:
            db.add(ScheduledAC(schedule_id=schedule_id, ac_id=ac_id))

    db.commit()
    db.refresh(schedule)

    return {"schedule": schedule, "ac_ids": _get_ac_ids_for_schedule(schedule_id, db)}

def delete_schedule(schedule_id: int, db: Session) -> None:
    """Delete a schedule (cascades to scheduled_acs rows)"""
    schedule = db.query(Schedule).filter(Schedule.id == schedule_id).first()
    if not schedule:
        raise HTTPException(status_code=404, detail="Schedule not found")
    db.delete(schedule)
    db.commit()