"""Schedule services - creation, listing, search, update, and removal of AC schedules"""
from typing import List, Optional
from fastapi import HTTPException, status
from sqlalchemy.orm import Session
from models import Schedule, AC, Group, Floor, User
from schema import ScheduleCreate, ScheduleUpdate


def list_schedules_by_building(building_id: int, db: Session, search: Optional[str] = None) -> List[Schedule]:
    """
    Return all schedules (both AC-targeted and group-targeted) belonging to a building.
    Optional search by schedule_name.
    """
    ac_schedules = (
        db.query(Schedule)
        .join(AC, Schedule.ac_id == AC.id)
        .join(Floor, AC.floor_id == Floor.id)
        .filter(Floor.building_id == building_id, Schedule.ac_id.isnot(None))
    )
    group_schedules = (
        db.query(Schedule)
        .join(Group, Schedule.group_id == Group.id)
        .filter(Group.building_id == building_id, Schedule.group_id.isnot(None))
    )

    if search:
        ac_schedules = ac_schedules.filter(Schedule.schedule_name.ilike(f"%{search}%"))
        group_schedules = group_schedules.filter(Schedule.schedule_name.ilike(f"%{search}%"))

    return ac_schedules.all() + group_schedules.all()


def create_schedule(schedule_data: ScheduleCreate, current_user: User, db: Session) -> Schedule:
    """Create a schedule targeting either a single AC or a group"""
    if schedule_data.group_id is not None:
        group = db.query(Group).filter(Group.id == schedule_data.group_id).first()
        if not group:
            raise HTTPException(status_code=404, detail="Group not found")
    else:
        ac = db.query(AC).filter(AC.id == schedule_data.ac_id).first()
        if not ac:
            raise HTTPException(status_code=404, detail="AC not found")

    new_schedule = Schedule(
        ac_id=schedule_data.ac_id,
        group_id=schedule_data.group_id,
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
    db.commit()
    db.refresh(new_schedule)
    return new_schedule

def update_schedule(schedule_id: int, schedule_data: ScheduleUpdate, db: Session) -> Schedule:
    """Edit an existing schedule (partial update)."""
    schedule = db.query(Schedule).filter(Schedule.id == schedule_id).first()
    if not schedule:
        raise HTTPException(status_code=404, detail="Schedule not found")

    # Resolve the schedule's current building, before any changes
    current_building_id = _get_schedule_building_id(schedule, db)

    update_fields = schedule_data.model_dump(exclude_unset=True)

    # If retargeting ac_id or group_id, validate the new target
    retargeting_ac = "ac_id" in update_fields and update_fields["ac_id"] is not None
    retargeting_group = "group_id" in update_fields and update_fields["group_id"] is not None

    if retargeting_ac and retargeting_group:
        raise HTTPException(status_code=422, detail="Cannot set both ac_id and group_id")

    if retargeting_ac:
        new_ac = db.query(AC).filter(AC.id == update_fields["ac_id"]).first()
        if not new_ac:
            raise HTTPException(status_code=404, detail="AC not found")
        new_building_id = (
            db.query(Floor.building_id).filter(Floor.id == new_ac.floor_id).scalar()
        )
        if new_building_id != current_building_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Cannot retarget schedule to an AC in a different building",
            )
        update_fields["group_id"] = None  # clear the other target

    elif retargeting_group:
        new_group = db.query(Group).filter(Group.id == update_fields["group_id"]).first()
        if not new_group:
            raise HTTPException(status_code=404, detail="Group not found")
        if new_group.building_id != current_building_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Cannot retarget schedule to a group in a different building",
            )
        update_fields["ac_id"] = None  # clear the other target

    new_start = update_fields.get("start_time", schedule.start_time)
    new_end = update_fields.get("end_time", schedule.end_time)
    if new_end <= new_start:
        raise HTTPException(status_code=422, detail="end_time must be after start_time")

    for field, value in update_fields.items():
        setattr(schedule, field, value)

    db.commit()
    db.refresh(schedule)
    return schedule


def _get_schedule_building_id(schedule: Schedule, db: Session) -> int:
    """Resolve which building a schedule currently belongs to, via its ac_id or group_id"""
    if schedule.group_id is not None:
        return db.query(Group.building_id).filter(Group.id == schedule.group_id).scalar()
    return (
        db.query(Floor.building_id)
        .join(AC, AC.floor_id == Floor.id)
        .filter(AC.id == schedule.ac_id)
        .scalar()
    )

def delete_schedule(schedule_id: int, db: Session) -> None:
    """Delete a schedule"""
    schedule = db.query(Schedule).filter(Schedule.id == schedule_id).first()
    if not schedule:
        raise HTTPException(status_code=404, detail="Schedule not found")
    db.delete(schedule)
    db.commit()