"""ORM Models - each class maps to a database table in the schema via SQLAlchemy"""

from sqlalchemy import Identity
from sqlalchemy import (
    Column,
    Integer,
    String,
    Boolean,
    Numeric,
    Text,
    Time,
    DateTime,
    func,
    CheckConstraint,
    ForeignKey,
    UniqueConstraint,
)
from sqlalchemy.dialects.postgresql import JSONB, ARRAY
from core.db import Base

class User(Base):
    __tablename__ = "users"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    username = Column(String(50), unique=True, nullable=False)
    email = Column(String(100), unique=True, nullable=False)
    password_hash = Column(Text, nullable=False)
    created_at = Column(DateTime, server_default=func.now())
    onboarding_completed = Column(Boolean, default=False)
    global_role_id = Column(Integer, ForeignKey("roles.id"), nullable=True)

    def __repr__(self):
        return f"<User {self.username}>"

class Role(Base):
    __tablename__ = "roles"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    role_name = Column(String(20), unique=True, nullable=False)

    def __repr__(self):
        return f"<Role {self.role_name}>"


# owner_user_id added
class Building(Base):
    __tablename__ = "building"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    owner_user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    type = Column(String(10), nullable=False)
    name = Column(String(100), nullable=False)
    address = Column(Text, nullable=False)
    city = Column(String(50), nullable=False)
    country = Column(String(50), nullable=False)
    created_at = Column(DateTime, server_default=func.now())

    __table_args__ = (
        CheckConstraint("type IN ('home', 'office')", name="chk_building_type"),
    )

    def __repr__(self):
        return f"<Building {self.name} ({self.type})>"


class Member(Base):
    __tablename__ = "members"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    building_id = Column(
        Integer, ForeignKey("building.id", ondelete="CASCADE"), nullable=False)
    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    role_id = Column(Integer, ForeignKey("roles.id"), nullable=False)
    joined_at = Column(DateTime, server_default=func.now())
    is_active = Column(Boolean, default=True)

    __table_args__ = (
        UniqueConstraint("building_id", "user_id", name="uq_building_user"),
    )

    def __repr__(self):
        return f"<Member user={self.user_id} building={self.building_id}>"


class Invite(Base):
    __tablename__ = "invites"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    building_id = Column(
        Integer, ForeignKey("building.id", ondelete="CASCADE"), nullable=False
    )
    invited_by = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    role_id = Column(Integer, ForeignKey("roles.id"), nullable=False)
    invite_code = Column(String(20), unique=True, nullable=False, index=True)
    invite_type = Column(String(20), nullable=False, default="single_use")
    email = Column(String(100), nullable=True)
    status = Column(String(20), default="pending")
    max_uses = Column(Integer, nullable=True)
    use_count = Column(Integer, default=0)
    created_at = Column(DateTime, server_default=func.now())
    expires_at = Column(DateTime, nullable=True)
    used_by = Column(ARRAY(Integer), default=list)

    __table_args__ = (
        CheckConstraint(
            "invite_type IN ('single_use', 'reusable')",
            name="chk_invite_type",
        ),
        CheckConstraint(
            "status IN ('pending', 'accepted', 'expired', 'cancelled')",
            name="chk_invite_status",
        ),
        CheckConstraint(
            "(invite_type = 'single_use' AND email IS NOT NULL) OR (invite_type = 'reusable')",
            name="chk_invite_email",
        ),
        CheckConstraint(
            "use_count <= max_uses OR max_uses IS NULL",
            name="chk_use_count",
        ),
    )

    def __repr__(self):
        return f"<Invite code={self.invite_code} type={self.invite_type} building={self.building_id}>"


class Floor(Base):
    __tablename__ = "floor"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    building_id = Column(
        Integer, ForeignKey("building.id", ondelete="CASCADE"), nullable=False
    )
    floor_name = Column(String(50), nullable=False)

    __table_args__ = (
        UniqueConstraint("building_id", "floor_name", name="uq_building_floor"),
    )

    def __repr__(self):
        return f"<Floor {self.floor_name} in building={self.building_id}>"


class AC(Base):
    __tablename__ = "ac"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    owner_user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    floor_id = Column(
        Integer, ForeignKey("floor.id", ondelete="CASCADE"), nullable=False
    )
    device_name = Column(String(100), nullable=False)
    brand_id = Column(Integer, ForeignKey("brands.id"), nullable=False)
    model = Column(String(50), nullable=True)
    is_setup_complete = Column(Boolean, default=False)
    created_at = Column(DateTime, server_default=func.now())

    def __repr__(self):
        return f"<AC {self.device_name} brand={self.brand_id}>"


class ACSettings(Base):
    __tablename__ = "ac_settings"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    ac_id = Column(
        Integer, ForeignKey("ac.id", ondelete="CASCADE"), nullable=False, unique=True
    )
    is_power_on = Column(Boolean, default=False)
    temperature = Column(Numeric(4, 1), default=24.0)
    fan_speed = Column(String(20), default="auto")
    mode = Column(String(20), default="cool")
    swing_enabled = Column(Boolean, default=False)
    eco_mode = Column(Boolean, default=False)
    changed_at = Column(DateTime, server_default=func.now(), onupdate=func.now())

    __table_args__ = (
        CheckConstraint(
            "fan_speed IN ('auto', 'low', 'medium', 'high')", name="chk_fan_speed"
        ),
        CheckConstraint(
            "mode IN ('cool', 'heat', 'fan', 'dry', 'auto')", name="chk_mode"
        ),
        CheckConstraint("temperature BETWEEN 16.0 AND 32.0", name="chk_temperature"),
    )

    def __repr__(self):
        return f"<ACSettings ac={self.ac_id} power={self.is_power_on} temp={self.temperature}>"

class Brand(Base):
    __tablename__ = "brands"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    brand_name = Column(String(50), unique=True, nullable=False)

    def __repr__(self):
        return f"<Brand {self.brand_name}>"


class IRCode(Base):
    __tablename__ = "ir_codes"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    brand_id = Column(
        Integer, ForeignKey("brands.id", ondelete="CASCADE"), nullable=False
    )
    command_name = Column(String(50), nullable=False)
    raw_data = Column(JSONB, nullable=False)
    protocol = Column(String(20), nullable=True)
    frequency = Column(Integer, default=38)
    is_verified = Column(Boolean, default=False)

    __table_args__ = (
        UniqueConstraint("brand_id", "command_name", name="uq_brand_command"),
    )

    def __repr__(self):
        return f"<IRCode brand={self.brand_id} command={self.command_name} verified={self.is_verified}>"
 

class Device(Base):
    __tablename__ = "devices"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    secret_key = Column(String(64), unique=True, nullable=False, index=True)
    invite_code = Column(String(20), unique=True, nullable=True, index=True)
    ac_id = Column(Integer, ForeignKey("ac.id", ondelete="SET NULL"), nullable=True, unique=True)
    status = Column(String(20), default="unclaimed")
    is_online = Column(Boolean, default=False)
    last_seen_at = Column(DateTime, nullable=True)
    created_at = Column(DateTime, server_default=func.now())

    __table_args__ = (
        CheckConstraint(
            "status IN ('unclaimed', 'claimed')",
            name="chk_device_status",
        ),
    )

    def __repr__(self):
        return f"<Device secret_key={self.secret_key[:8]}... status={self.status}>"

class SensorReading(Base):
    __tablename__ = "sensor_readings"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    device_id = Column(Integer, ForeignKey("devices.id", ondelete="CASCADE"), nullable=False)
    surrounding_temperature = Column(Numeric(5, 2), nullable=True)
    room_humidity = Column(Numeric(5, 2), nullable=True)
    power_usage = Column(Numeric(10, 2), nullable=True)
    energy_usage = Column(Numeric(10, 2), nullable=True)
    current_consumption = Column(Numeric(10, 2), nullable=True)
    voltage = Column(Numeric(6, 2), nullable=True)
    hardware_power_on = Column(Boolean, nullable=True)
    timestamp = Column(DateTime, server_default=func.now())

    __table_args__ = (
        CheckConstraint(
            "surrounding_temperature BETWEEN -20.0 AND 60.0",
            name="chk_surrounding_temp",
        ),
        CheckConstraint("room_humidity BETWEEN 0 AND 100", name="chk_room_humidity"),
    )

    def __repr__(self):
        return f"<SensorReading device={self.device_id} power={self.power_usage}>"

    def __repr__(self):
        return (
            f"<SensorReading ac={self.ac_id} "
            f"temp={self.surrounding_temperature}"
            f"power={self.power_usage}>"
        )

class Group(Base):
    __tablename__ = "groups"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    building_id = Column(
        Integer, ForeignKey("building.id", ondelete="CASCADE"), nullable=False
    )
    group_name = Column(String(100), nullable=False)
    created_at = Column(DateTime, server_default=func.now())

    __table_args__ = (
        UniqueConstraint("building_id", "group_name", name="uq_building_group_name"),
    )

    def __repr__(self):
        return f"<Group {self.group_name} building={self.building_id}>"

class GroupMember(Base):
    __tablename__ = "group_members"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    group_id = Column(
        Integer, ForeignKey("groups.id", ondelete="CASCADE"), nullable=False
    )
    ac_id = Column(Integer, ForeignKey("ac.id", ondelete="CASCADE"), nullable=False)
    added_at = Column(DateTime, server_default=func.now())

    __table_args__ = (
        UniqueConstraint("group_id", "ac_id", name="uq_group_ac"),
    )

    def __repr__(self):
        return f"<GroupMember group={self.group_id} ac={self.ac_id}>"
    

class Schedule(Base):
    __tablename__ = "schedules"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    schedule_name = Column(String(100), nullable=False)
    days_of_week = Column(ARRAY(Integer), nullable=True)
    start_time = Column(Time, nullable=False)
    end_time = Column(Time, nullable=False)
    is_power_on = Column(Boolean, default=False)
    temperature = Column(Numeric(4, 1), default=24.0)
    fan_speed = Column(String(20), default="auto")
    mode = Column(String(20), default="cool")
    eco_mode = Column(Boolean, default=False)
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime, server_default=func.now())

    __table_args__ = (
        CheckConstraint(
            "fan_speed IN ('auto', 'low', 'medium', 'high')",
            name="chk_fan_speed",
        ),
        CheckConstraint(
            "mode IN ('cool', 'heat', 'fan', 'dry', 'auto')",
            name="chk_mode",
        ),
        CheckConstraint("start_time < end_time", name="chk_time_order"),
    )

    def __repr__(self):
        return f"<Schedule {self.schedule_name} {self.start_time}-{self.end_time}>"


class ScheduledAC(Base):
    __tablename__ = "scheduled_acs"
    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    schedule_id = Column(Integer, ForeignKey("schedules.id", ondelete="CASCADE"), nullable=False)
    ac_id = Column(Integer, ForeignKey("ac.id", ondelete="CASCADE"), nullable=False)

    __table_args__ =(
        UniqueConstraint("schedule_id", "ac_id", name="uq_schedule_ac"),
    )
    def __repr__(self):
        return f"<ScheduledAC schedule={self.schedule_id} ac={self.ac_id}>"

class NotificationPreference(Base):
    __tablename__ = "notification_preferences"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, unique=True
    )
    preferences = Column(JSONB, nullable=False, default=dict)
    updated_at = Column(DateTime, server_default=func.now(), onupdate=func.now())

    def __repr__(self):
        return f"<NotificationPreference user={self.user_id}>"

class Notification(Base):
    __tablename__ = "notifications"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    type = Column(String(50), nullable=False)  # matches a preference key, e.g. "ac_control_alerts"
    title = Column(String(150), nullable=False)
    message = Column(Text, nullable=False)
    is_read = Column(Boolean, default=False, nullable=False)
    created_at = Column(DateTime, server_default=func.now(), index=True)

    def __repr__(self):
        return f"<Notification user={self.user_id} type={self.type} read={self.is_read}>"

class DeviceToken(Base):
    __tablename__ = "device_tokens"

    id = Column(Integer, Identity(start=1, increment=1), primary_key=True)
    user_id = Column(Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True)
    fcm_token = Column(String(255), nullable=False, unique=True)
    created_at = Column(DateTime, server_default=func.now())
    updated_at = Column(DateTime, server_default=func.now(), onupdate=func.now())

    def __repr__(self):
        return f"<DeviceToken user={self.user_id}>"