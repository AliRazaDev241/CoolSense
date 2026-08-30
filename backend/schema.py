"""Pydantic schemas for API request and response validation"""

from typing import Literal, Optional, List, Any
from datetime import datetime, time
from pydantic import BaseModel, ConfigDict, Field, EmailStr, field_validator
import re

class UserRegister(BaseModel):
    """Validates input on the Register screen before insertion into Users table"""

    username: str = Field(max_length=50, min_length=3, pattern=r"^[a-zA-Z0-9_]+$")

    email: EmailStr = Field(max_length=100)

    password: str = Field(min_length=8, max_length=100)

    confirm_password: str = Field(min_length=8, max_length=100)

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v):
        """Validate password strength"""
        errors = []

        if len(v) < 8:
            errors.append("at least 8 characters")
        if not re.search(r"[A-Z]", v):
            errors.append("at least one uppercase letter")
        if not re.search(r"[a-z]", v):
            errors.append("at least one lowercase letter")
        if not re.search(r"\d", v):
            errors.append("at least one number")
        if not re.search(r"[!@#$%^&*(),.?\":{}|<>]", v):
            errors.append("at least one special character")

        if errors:
            raise ValueError(f"Password must contain: {', '.join(errors)}")
        return v

    @field_validator("confirm_password")
    @classmethod
    def passwords_match(cls, v, info):
        password = info.data.get("password")
        if password is not None and v != password:
            raise ValueError("passwords do not match")
        return v

class UserLogin(BaseModel):
    """Validates credentials submitted on the Login screen"""

    email: EmailStr
    password: str = Field(min_length=1)


class UserResponse(BaseModel):
    """Reads data from Users table"""

    id: int
    username: str
    onboarding_completed: bool
    building_id: int | None = None

    model_config = ConfigDict(from_attributes=True)


class Token(BaseModel):
    """Returned on successful login/register"""

    access_token: str
    token_type: Literal["bearer"] = "bearer"


class AuthResponse(BaseModel):
    """Combined payload returned after login/register"""

    token: Token
    user: UserResponse

class MyRoleResponse(BaseModel):
    tier: str
    role_name: str

class BuildingCreate(BaseModel):
    """Validates input when a user creates a new building (becomes manager/owner)"""

    type: Literal["home", "office"]
    name: str = Field(min_length=1, max_length=100)
    address: str = Field(min_length=1)
    city: str = Field(min_length=1, max_length=50)
    country: str = Field(min_length=1, max_length=50)


class BuildingResponse(BaseModel):
    """Reads data from Building table"""

    id: int
    type: Literal["home", "office"]
    name: str

    model_config = ConfigDict(from_attributes=True)


class InviteJoin(BaseModel):
    """Validates input when a user attempts to join a building using an invite code"""

    invite_code: str = Field(min_length=1, max_length=20)

class MemberResponse(BaseModel):
    """Reads data from Member table"""

    id: int
    building_id: int
    user_id: int
    role_id: int
    joined_at: datetime
    is_active: bool

    model_config = ConfigDict(from_attributes=True)


class MemberListResponse(BaseModel):
    """Minimal member info for listing purposes"""

    id: int
    username: str
    email: str
    model_config = ConfigDict(from_attributes=True)


class BuildingMembersResponse(BaseModel):
    """Members of a building, grouped for display: one manager + a list of members"""

    manager: MemberListResponse
    members: list[MemberListResponse]


class InviteCreate(BaseModel):
    """Validates input when a manager creates an invite for their building"""

    building_id: int
    invite_type: Literal["single_use", "reusable"]
    email: Optional[EmailStr] = None
    max_uses: Optional[int] = Field(default=None, gt=0)
    expires_at: Optional[datetime] = None

    @field_validator("email")
    @classmethod
    def email_required_for_single_use(cls, v, info):
        invite_type = info.data.get("invite_type")
        if invite_type == "single_use" and v is None:
            raise ValueError("email is required for single_use invites")
        return v

    @field_validator("max_uses")
    @classmethod
    def max_uses_only_for_reusable(cls, v, info):
        invite_type = info.data.get("invite_type")
        if invite_type == "single_use" and v is not None:
            raise ValueError("max_uses is not applicable to single_use invites")
        return v


class InviteResponse(BaseModel):
    """Returned after creating an invite"""
    invite_code: str
    expires_at: Optional[datetime] = None
    invite_type: Literal["single_use", "reusable"]
    email: Optional[str] = None
    max_uses: Optional[int] = None
    used_by: List[int] = []

    model_config = ConfigDict(from_attributes=True)

class FloorResponse(BaseModel):
    id: int
    floor_name: str
    building_id: int
    model_config = ConfigDict(from_attributes=True)

class FloorListResponse(BaseModel):
    id: int
    floor_name: str
    building_id: int
    total_acs: int
    model_config = ConfigDict(from_attributes=True)

class FloorMetricsResponse(BaseModel):
    total_acs: int
    active_acs: int
    idle_acs: int
    avg_temperature: Optional[float] = None


class ACListResponse(BaseModel):
    id: int
    device_name: str
    brand: str
    model: Optional[str] = None
    floor_id: int
    is_power_on: Optional[bool] = None
    temperature: Optional[float] = None
    is_setup_complete: bool
    model_config = ConfigDict(from_attributes=True)

class ACUpdate(BaseModel):
    """Validates input when updating an AC's details"""

    device_name: Optional[str] = Field(default=None, min_length=1, max_length=100)
    brand: Optional[str] = Field(default=None, min_length=1, max_length=50)
    model: Optional[str] = Field(default=None, max_length=50)

class GroupCreate(BaseModel):
    """Validates input when a manager creates a group of ACs within a building"""

    group_name: str = Field(min_length=1, max_length=100)
    building_id: int
    ac_ids: List[int] = Field(min_length=1)


class GroupResponse(BaseModel):
    """Returned for both group creation and listing — used for filter selection"""

    id: int
    group_name: str
    ac_ids: List[int]




class ACSettingsResponse(BaseModel):
    id: int
    ac_id: int
    is_power_on: bool
    temperature: float
    fan_speed: str
    mode: str
    swing_enabled: bool
    eco_mode: bool
    changed_at: datetime

    model_config = ConfigDict(from_attributes=True)
class ACSettingsBulkUpdate(BaseModel):
    """Validates input when updating settings for one or more ACs at once (e.g. group/filter remote control)"""

    ac_ids: List[int]
    is_power_on: Optional[bool] = None
    temperature: Optional[float] = Field(default=None, ge=16.0, le=32.0)
    fan_speed: Optional[Literal["auto", "low", "medium", "high"]] = None
    mode: Optional[Literal["cool", "heat", "fan", "dry", "auto"]] = None
    swing_enabled: Optional[bool] = None
    eco_mode: Optional[bool] = None

    model_config = ConfigDict(extra="forbid")

class ACSettingsBulkResponse(BaseModel):
    """Returned after a bulk update - one entry per AC updated"""
    updated: List[ACSettingsResponse]

class FieldAggregate(BaseModel):
    value: Optional[Any] = None   # populated only if all ACs agree
    is_mixed: bool

class ACSettingsAggregateResponse(BaseModel):
    is_power_on: FieldAggregate
    temperature: FieldAggregate
    fan_speed: FieldAggregate
    mode: FieldAggregate
    swing_enabled: FieldAggregate
    eco_mode: FieldAggregate
    temperature_anchor: float  # always populated, used as base for +/- when mixed

class ACSettingsBulkResultItem(BaseModel):

    ac_id: int
    committed: bool
    delivery_status: Literal["executed", "failed", "no_communication"]
    detail: Optional[str] = None


class ACSettingsBulkResponse(BaseModel):

    updated: List[ACSettingsResponse]
    results: List[ACSettingsBulkResultItem]

class SensorReadingResponse(BaseModel):
    id: int
    ac_id: int
    surrounding_temperature: Optional[float] = None
    room_humidity: Optional[float] = None
    power_usage: Optional[float] = None
    current_consumption: Optional[float] = None
    voltage: Optional[float] = None
    hardware_power_on: Optional[bool] = None
    timestamp: datetime

    model_config = ConfigDict(from_attributes=True)

class SensorReadingAggregateResponse(BaseModel):
    surrounding_temperature: Optional[float] = None  # averaged
    room_humidity: Optional[float] = None             # averaged
    power_usage: Optional[float] = None                # summed
    current_consumption: Optional[float] = None        # summed
    voltage: Optional[float] = None                    # averaged
    hardware_power_on: FieldAggregate
    ac_count: int          # how many ACs' readings were actually included
    timestamp: datetime    # oldest ("as of") among the included readings


class StatsFilter:
    """Not a schema — just documents the Literal used across stats endpoints"""
    pass

FilterPeriod = Literal["1D", "7D", "30D"]

class AvailableFiltersResponse(BaseModel):
    available_filters: List[FilterPeriod]


class StatsSummaryResponse(BaseModel):
    total_power_usage: float
    active_ac_count: int
    total_ac_count: int
class TrendPoint(BaseModel):
    label: str
    value: float
class StatsTrendResponse(BaseModel):
    points: List[TrendPoint]

class FloorPowerEntry(BaseModel):
    value: float
    percentage: float

class StatsByFloorResponse(BaseModel):
    floors: dict[str, FloorPowerEntry]

class HourlyUsageEntry(BaseModel):
    hour: int
    value: float
    intensity: float

class StatsByHourResponse(BaseModel):
    hours: List[HourlyUsageEntry]

class ComparisonEntry(BaseModel):
    label: str
    current: float
    previous: float
class StatsComparisonResponse(BaseModel):
    comparisons: List[ComparisonEntry]

class FloorCreate(BaseModel):
    building_id: int
    floor_name: str = Field(min_length=1, max_length=50)


class ACCreate(BaseModel):
    floor_id: int
    device_name: str = Field(min_length=1, max_length=100)
    brand: str = Field(min_length=1, max_length=50)
    model: Optional[str] = Field(default=None, max_length=50)

class ScheduleCreate(BaseModel):
    """Validates input when a manager creates a schedule targeting one or more ACs"""

    ac_ids: List[int] = Field(min_length=1)
    schedule_name: str = Field(min_length=1, max_length=100)
    days_of_week: Optional[List[int]] = None
    start_time: time
    end_time: time
    is_power_on: bool = False
    temperature: float = Field(default=24.0, ge=16.0, le=32.0)
    fan_speed: Literal["auto", "low", "medium", "high"] = "auto"
    mode: Literal["cool", "heat", "fan", "dry", "auto"] = "cool"
    eco_mode: bool = False
    @field_validator("end_time")
    @classmethod
    def end_after_start(cls, v, info):
        start = info.data.get("start_time")
        if start is not None and v <= start:
            raise ValueError("end_time must be after start_time")
        return v

class ScheduleUpdate(BaseModel):
    """Validates input when a manager edits an existing schedule"""

    ac_ids: Optional[List[int]] = Field(default=None, min_length=1)
    schedule_name: Optional[str] = Field(default=None, min_length=1, max_length=100)
    days_of_week: Optional[List[int]] = None
    start_time: Optional[time] = None
    end_time: Optional[time] = None
    is_power_on: Optional[bool] = None
    temperature: Optional[float] = Field(default=None, ge=16.0, le=32.0)
    fan_speed: Optional[Literal["auto", "low", "medium", "high"]] = None
    mode: Optional[Literal["cool", "heat", "fan", "dry", "auto"]] = None
    eco_mode: Optional[bool] = None
    is_active: Optional[bool] = None


class ScheduleResponse(BaseModel):
    """Reads data from Schedule table, plus the list of ACs it applies to"""
    id: int
    user_id: int
    ac_ids: List[int]
    schedule_name: str
    days_of_week: Optional[List[int]] = None
    start_time: time
    end_time: time
    is_power_on: bool
    temperature: float
    fan_speed: str
    mode: str
    eco_mode: bool
    is_active: bool
    created_at: datetime

class TechnicianCreate(BaseModel):
    """Validates input when an admin creates a technician account"""

    username: str = Field(max_length=50, min_length=3, pattern=r"^[a-zA-Z0-9_]+$")
    email: EmailStr = Field(max_length=100)
    password: str = Field(min_length=8, max_length=100)
    confirm_password: str = Field(min_length=8, max_length=100)

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v):
        errors = []
        if len(v) < 8:
            errors.append("at least 8 characters")
        if not re.search(r"[A-Z]", v):
            errors.append("at least one uppercase letter")
        if not re.search(r"[a-z]", v):
            errors.append("at least one lowercase letter")
        if not re.search(r"\d", v):
            errors.append("at least one number")
        if not re.search(r"[!@#$%^&*(),.?\":{}|<>]", v):
            errors.append("at least one special character")
        if errors:
            raise ValueError(f"Password must contain: {', '.join(errors)}")
        return v
    @field_validator("confirm_password")
    @classmethod
    def passwords_match(cls, v, info):
        password = info.data.get("password")
        if password is not None and v != password:
            raise ValueError("passwords do not match")
        return v
class TechnicianUpdate(BaseModel):
    """Validates input when an admin edits a technician's account"""

    username: Optional[str] = Field(default=None, max_length=50, min_length=3, pattern=r"^[a-zA-Z0-9_]+$")
    email: Optional[EmailStr] = Field(default=None, max_length=100)
    password: Optional[str] = Field(default=None, min_length=8, max_length=100)
    confirm_password: Optional[str] = Field(default=None, min_length=8, max_length=100)

    @field_validator("password")
    @classmethod
    def validate_password_strength(cls, v):
        if v is None:
            return v
        errors = []
        if len(v) < 8:
            errors.append("at least 8 characters")
        if not re.search(r"[A-Z]", v):
            errors.append("at least one uppercase letter")
        if not re.search(r"[a-z]", v):
            errors.append("at least one lowercase letter")
        if not re.search(r"\d", v):
            errors.append("at least one number")
        if not re.search(r"[!@#$%^&*(),.?\":{}|<>]", v):
            errors.append("at least one special character")
        if errors:
            raise ValueError(f"Password must contain: {', '.join(errors)}")
        return v

    @field_validator("confirm_password")
    @classmethod
    def passwords_match(cls, v, info):
        password = info.data.get("password")
        if (v is None) != (password is None):
            raise ValueError("Both password and confirm_password must be provided together")
        if v is not None and password is not None and v != password:
            raise ValueError("passwords do not match")
        return v

class TechnicianResponse(BaseModel):
    id: int
    username: str
    email: str
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)

class MeResponse(BaseModel):
    """Unified identity + role info for the logged-in user, works for all account types"""

    id: int
    username: str
    email: str
    onboarding_completed: bool
    tier: Optional[str] = None
    role_name: Optional[str] = None
    building_id: Optional[int] = None

class UsageDay(BaseModel):
    """Single day's energy consumption"""
    date: str
    consumption: float

class DeviceAnalyticsResponse(BaseModel):
    """Device-wide analytics for the admin device monitor screen"""
    total_devices: int
    online_devices: int
    today_energy_usage: float

class UserGrowthPoint(BaseModel):
    label: str
    count: int

class UserAnalyticsResponse(BaseModel):
    """Monthly new-user signup counts, most recent N months"""

    points: List[UserGrowthPoint]
    growth_percentage: Optional[float] = None

class UsageDay(BaseModel):
    date: str
    consumption: float


class WeeklyEnergyResponse(BaseModel):
    """Weekly energy breakdown for the bar chart, plus average/peak/lowest"""
    daily_breakdown: List[UsageDay]
    average_daily_consumption: float
    peak_usage_day: Optional[UsageDay] = None
    lowest_usage_day: Optional[UsageDay] = None

class LogEntry(BaseModel):
    timestamp: Optional[str] = None
    level: Optional[str] = None
    name: Optional[str] = None
    message: str

class LogsResponse(BaseModel):
    log_type: str
    entries: List[LogEntry]


 
class IRCodeCreate(BaseModel):
    """One command's IR code, as captured by the Initializer device."""
 
    command_name: str = Field(min_length=1, max_length=50)
    # JSONB column on the model — shape depends on protocol (e.g. NEC vs
    # raw timing array), so left as Any rather than a fixed structure.
    # ASSUMPTION: accepting whatever JSON-serializable shape the ESP sends;
    # tighten this to a specific model if you standardize the capture format.
    raw_data: Any
    protocol: Optional[str] = Field(default=None, max_length=20)
    frequency: int = 38
    is_verified: bool = False
 
 
class BrandRegisterRequest(BaseModel):
    """Validates input when the Initializer registers a brand + its IR codes."""
 
    brand_name: str = Field(min_length=1, max_length=50)
    ir_codes: List[IRCodeCreate] = Field(min_length=1)
 
 
class IRCodeResponse(BaseModel):
    id: int
    command_name: str
    protocol: Optional[str] = None
    frequency: int
    is_verified: bool
 
    model_config = ConfigDict(from_attributes=True)
 
 
class BrandRegisterResponse(BaseModel):
    brand_id: int
    brand_name: str
    codes_registered: int
    ir_codes: List[IRCodeResponse]


class DeviceInitializationRequest(BaseModel):
    secret_key: str = Field(min_length=1, max_length=64)
    # Required for a brand-new device (first-ever call) and for every call
    # while still unclaimed (must match the stored value each time).
    # Omitted/None once claimed — the ESP stops generating it.
    invite_code: Optional[str] = Field(default=None, max_length=20)


class DeviceInitializationResponse(BaseModel):
    device_id: int
    ac_id: int
    status: str


class DeviceLinkRequest(BaseModel):
    ac_id: int
    invite_code: str = Field(min_length=1, max_length=20)


class DeviceLinkResponse(BaseModel):
    device_id: int
    ac_id: int
    status: str
    ac_setup_complete: bool



class SensorReadingCreate(BaseModel):
    """Validates input when an ESP32 posts a sensor reading. Doubles as the
    post-claim heartbeat — secret_key identifies the device the same way it
    does in DeviceInitializationRequest."""

    secret_key: str = Field(min_length=1, max_length=64)
    surrounding_temperature: Optional[float] = Field(default=None, ge=-20.0, le=60.0)
    room_humidity: Optional[float] = Field(default=None, ge=0.0, le=100.0)
    power_usage: Optional[float] = None
    energy_usage: Optional[float] = None
    current_consumption: Optional[float] = None
    voltage: Optional[float] = None
    hardware_power_on: Optional[bool] = None


class SensorReadingIngestResponse(BaseModel):
    id: int
    device_id: int
    ac_id: int
    timestamp: datetime

class BrandResponse(BaseModel):
    """Minimal brand info for dropdown population"""

    id: int
    brand_name: str

    model_config = ConfigDict(from_attributes=True)


class NotificationPreferencesResponse(BaseModel):
    preferences: dict[str, bool]


class NotificationPreferencesUpdate(BaseModel):
    preferences: dict[str, bool]

class NotificationResponse(BaseModel):
    id: int
    type: str
    title: str
    message: str
    is_read: bool
    created_at: datetime
    class Config:
        from_attributes = True

class NotificationListResponse(BaseModel):
    notifications: list[NotificationResponse]
    unread_count: int
#newly added for password reset

class ForgotPasswordRequest(BaseModel):
    email: EmailStr


class ResetPasswordRequest(BaseModel):
    token: str
    new_password: str = Field(min_length=8, max_length=100)


class GoogleAuthRequest(BaseModel):
    """Validates input when a client submits a Firebase ID token after Google sign-in"""
    id_token: str = Field(min_length=1)

class UsernameUpdate(BaseModel):
    username: str = Field(max_length=50, min_length=3, pattern=r"^[a-zA-Z0-9_]+$")


class PasswordUpdate(BaseModel):
    current_password: str = Field(min_length=1)
    new_password: str = Field(min_length=8, max_length=100)
    confirm_password: str = Field(min_length=8, max_length=100)

    @field_validator("new_password")
    @classmethod
    def validate_password_strength(cls, v):
        errors = []
        if not re.search(r"[A-Z]", v):
            errors.append("at least one uppercase letter")
        if not re.search(r"[a-z]", v):
            errors.append("at least one lowercase letter")
        if not re.search(r"\d", v):
            errors.append("at least one number")
        if not re.search(r"[!@#$%^&*(),.?\":{}|<>]", v):
            errors.append("at least one special character")
        if errors:
            raise ValueError(f"Password must contain: {', '.join(errors)}")
        return v

    @field_validator("confirm_password")
    @classmethod
    def passwords_match(cls, v, info):
        new_password = info.data.get("new_password")
        if new_password is not None and v != new_password:
            raise ValueError("passwords do not match")
        return v

class DeviceTokenRegister(BaseModel):
    fcm_token: str = Field(min_length=1)


class DeviceIRCodeResponse(BaseModel):
    command_name: str
    raw_data: Any
    protocol: Optional[str] = None
    frequency: int
    is_verified: bool

    model_config = ConfigDict(from_attributes=True)


class DeviceInitializationResponse(BaseModel):
    device_id: int
    ac_id: int
    status: str
    brand_id: Optional[int] = None
    brand_name: Optional[str] = None
    ir_codes: List[DeviceIRCodeResponse] = []

class DeviceReportStateRequest(BaseModel):
    secret_key: str = Field(min_length=1, max_length=64)
    is_power_on: Optional[bool] = None
    temperature: Optional[float] = Field(default=None, ge=16.0, le=32.0)
    fan_speed: Optional[Literal["auto", "low", "medium", "high"]] = None
    mode: Optional[Literal["cool", "heat", "fan", "dry", "auto"]] = None
    swing_enabled: Optional[bool] = None
    eco_mode: Optional[bool] = None

    model_config = ConfigDict(extra="forbid")


class DeviceReportStateResponse(BaseModel):
    ac_id: int
    updated: bool