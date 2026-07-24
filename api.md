# API Reference

## Authentication

### Register

#### **Endpoint:** `POST /auth/register`

##### Usage
Create a new user account.

##### Request
```json
{
  "username": "string",
  "email": "user@example.com",
  "password": "string",
  "confirm_password": "string"
}
```

**Constraints:**
- `username`: 3–50 chars, letters/numbers/underscores only
- `password`: 8–100 chars, must contain uppercase, lowercase, number, special character
- `confirm_password`: must match `password`

##### Response — `200 OK`
```json
{
  "token": {
    "access_token": "string",
    "token_type": "bearer"
  },
  "user": {
    "id": 0,
    "username": "string",
    "onboarding_completed": true,
    "building_id": 1
  }
}
```

##### Errors
400 Email already registered
400 Username already taken
422 Validation error

**422 example — weak password:**
```json
{
  "detail": [
    {
      "type": "value_error",
      "loc": ["body", "password"],
      "msg": "Value error, Password must contain: at least one uppercase letter, at least one special character",
      "input": "trueture123",
      "ctx": { "error": {} }
    }
  ]
}
```

**422 example — password mismatch:**
```json
{
  "detail": [
    {
      "type": "value_error",
      "loc": ["body", "confirm_password"],
      "msg": "Value error, passwords do not match",
      "input": "trietie123",
      "ctx": { "error": {} }
    }
  ]
}
```

**422 example — invalid email format:**
```json
{
  "detail": [
    {
      "type": "value_error",
      "loc": ["body", "email"],
      "msg": "value is not a valid email address: An email address must have an @-sign.",
      "input": "hi.com",
      "ctx": { "reason": "An email address must have an @-sign." }
    }
  ]
}
```

---

### Login

#### **Endpoint:** `POST /auth/login`

##### Usage
Authenticate an existing user and receive an access token.

##### Request
```json
{
  "email": "user@example.com",
  "password": "string"
}
```

##### Response — `200 OK`
```json
{
  "token": {
    "access_token": "string",
    "token_type": "bearer"
  },
  "user": {
    "id": 0,
    "username": "string",
    "onboarding_completed": true,
    "building_id": 1
  }
}
```

##### Errors
401 Invalid email or password
422 Validation error

---

## Get Current User

**Page:** App-wide (called once after login/app-start)

**Endpoint:** `GET /auth/me`

*Requires authentication (Bearer token). Returns the logged-in user's identity plus their role tier and building, resolved dynamically. Works for all account types — regular members (homeowner/officemanager/employee/familymember), and admin/technician (who have no building).*

### Request

No parameters.

### Response — `200 OK`

**Regular member, active in a building:**
```json
{
  "id": 3,
  "username": "officemgr1",
  "email": "officemgr1@coolsense.io",
  "onboarding_completed": true,
  "tier": "manager",
  "role_name": "officemanager",
  "building_id": 1
}
```

**Admin or technician (no building):**
```json
{
  "id": 1,
  "username": "admin1",
  "email": "admin1@coolsense.com",
  "onboarding_completed": true,
  "tier": "admin",
  "role_name": "admin",
  "building_id": null
}
```

**New user, not yet in any building:**
```json
{
  "id": 20,
  "username": "newuser",
  "email": "newuser@example.com",
  "onboarding_completed": false,
  "tier": null,
  "role_name": null,
  "building_id": null
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 401 | Not authenticated / invalid or expired token |


## New Account Onboarding

### Create Building

#### **Endpoint:** `POST /building/create`
*Requires authentication (Bearer token).*

##### Usage
Create a new building (home or office) owned by the authenticated user.

##### Request
```json
{
  "type": "home",
  "name": "Home Sweet Home",
  "address": "A-19 block B N. Nazimabad",
  "city": "Karachi",
  "country": "Pakistan"
}
```

**Constraints:**
- `type`: must be exactly `"home"` or `"office"`
- `name`: 1–100 chars
- `address`: min 1 char (no max length enforced)
- `city`: 1–50 chars
- `country`: 1–50 chars

##### Response — `200 OK`
```json
{
  "id": 1,
  "type": "home",
  "name": "Home Sweet Home"
}
```

##### Errors
401 Not authenticated / invalid or expired token
422 Validation error

**422 example — invalid type:**
```json
{
  "detail": [
    {
      "type": "literal_error",
      "loc": ["body", "type"],
      "msg": "Input should be 'home' or 'office'",
      "input": "spaceship"
    }
  ]
}
```

**422 example — missing required field:**
```json
{
  "detail": [
    {
      "type": "missing",
      "loc": ["body", "name"],
      "msg": "Field required",
      "input": {}
    }
  ]
}
```

---

### Join Building

#### **Endpoint:** `POST /building/join`
*Requires authentication (Bearer token).*

##### Usage
Join an existing building using an invite code.

##### Request
```json
{
  "invite_code": "headache1"
}
```

**Constraints:**
- `invite_code`: 1–20 chars

##### Response — `200 OK`
```json
{
  "id": 2,
  "building_id": 1,
  "user_id": 3,
  "role_id": 3,
  "joined_at": "2026-07-06T15:45:06.671097",
  "is_active": true
}
```

##### Errors
400 Invalid, expired, or fully used invite code
401 Not authenticated / invalid or expired token
422 Validation error

**400 example:**
```json
{
  "detail": "Invalid, expired, or fully used invite code"
}
```

**422 example — invite code too long:**
```json
{
  "detail": [
    {
      "type": "string_too_long",
      "loc": ["body", "invite_code"],
      "msg": "String should have at most 20 characters",
      "input": "aVeryLongInviteCodeThatExceedsTheLimit"
    }
  ]
}
```
### Get My Role

#### **Endpoint:** `GET /building/{building_id}/my-role`
*Requires authentication (Bearer token). Any active member of the building can call this.*

##### Usage
Fetch the current user's role tier and specific role name for a building. This is how the frontend discovers what a user is allowed to do — there is no role embedded in the JWT.

##### Parameter
building_id *
integer
(path)

##### Response — `200 OK`
```json
{
  "tier": "manager",
  "role_name": "homeowner"
}
```

##### Errors
403 Not a member of this building
422 Validation error

---
---

## Dashboard

### Remote Feature

#### **Endpoint:** `GET /ACsettings`

##### Usage
Fetch settings for one or more ACs, for display on the remote. A single `ac_id` returns real values with `is_mixed=False` everywhere. Multiple `ac_ids` return per-field aggregation; disagreeing fields come back `is_mixed=True`, `value=None`.

##### Parameter
ac_ids *
array\<integer\>
(query)

##### Request
```json
{
  "ac_ids": [0],
  "is_power_on": true,
  "temperature": 0,
  "fan_speed": "string",
  "mode": "string",
  "swing_enabled": true,
  "eco_mode": true
}
```

##### Response — `200 OK`
```json
{
  "is_power_on": { "value": "string", "is_mixed": true },
  "temperature": { "value": "string", "is_mixed": true },
  "fan_speed": { "value": "string", "is_mixed": true },
  "mode": { "value": "string", "is_mixed": true },
  "swing_enabled": { "value": "string", "is_mixed": true },
  "eco_mode": { "value": "string", "is_mixed": true },
  "temperature_anchor": 0
}
```

##### Errors
403 Not a member of this building, or insufficient role
404 One or more AC ids not found
422 `ac_ids` must contain at least one id

---

#### **Endpoint:** `GET /sensor_readings`

##### Usage
Fetch sensor readings for one or more ACs. A single `ac_id` returns that AC's real values. Multiple `ac_ids` return averaged/summed values — see `SensorReadingAggregateResponse` field comments for which fields average vs sum.

##### Parameter
ac_ids *
array\<integer\>
(query)

##### Request
```json
{
  "ac_ids": [0],
  "is_power_on": true,
  "temperature": 0,
  "fan_speed": "string",
  "mode": "string",
  "swing_enabled": true,
  "eco_mode": true
}
```

##### Response — `200 OK`
```json
{
  "surrounding_temperature": 0,
  "outside_temperature": 0,
  "room_humidity": 0,
  "power_usage": 0,
  "current_consumption": 0,
  "voltage": 0,
  "hardware_power_on": { "value": "string", "is_mixed": true },
  "ac_count": 0,
  "timestamp": "2026-07-09T18:23:44.005Z"
}
```

##### Errors
403 Not a member of this building, or insufficient role
404 None of the selected ACs have reported a reading yet
422 `ac_ids` must contain at least one id

---

#### **Endpoint:** `PATCH /ACsettings/bulk`

##### Usage
Apply an AC settings change to one or more ACs at once (e.g. group/filter remote control).

##### Request
```json
{
  "ac_ids": [0],
  "is_power_on": true,
  "temperature": 0,
  "fan_speed": "string",
  "mode": "string",
  "swing_enabled": true,
  "eco_mode": true
}
```
**Constraints:**
- `fan_speed`: must be one of `auto`, `low`, `medium`, `high`
- `mode`: must be one of `cool`, `heat`, `fan`, `dry`, `auto`
- `temperature`: must be between 16.0 and 32.0

##### Response — `200 OK`
```json
{
  "updated": [
    {
      "id": 0,
      "ac_id": 0,
      "is_power_on": true,
      "temperature": 0,
      "fan_speed": "string",
      "mode": "string",
      "swing_enabled": true,
      "eco_mode": true,
      "changed_at": "2026-07-09T18:25:54.344Z"
    }
  ]
}
```

##### Errors
400 AC ids span more than one building
403 Not a member of this building, or insufficient role
404 One or more AC ids not found
422 Validation error

---

### Filter Feature

#### **Endpoint:** `GET /floor/{building_id}`

##### Usage
List all floors in a building.

##### Parameter
building_id *
integer
(path)

##### Response — `200 OK`
```json
[
  {
    "id": 0,
    "floor_name": "string",
    "building_id": 0
  }
]
```

##### Errors
422 Validation error

---

#### **Endpoint:** `GET /ac/floor/{floor_id}`

##### Usage
List all ACs on a given floor.

##### Parameter
floor_id *
integer
(path)

##### Response — `200 OK`
```json
[
  {
    "id": 0,
    "device_name": "string",
    "brand": "string",
    "model": "string",
    "floor_id": 0
  }
]
```

##### Errors
422 Validation error

---

#### **Endpoint:** `POST /group/create`

##### Usage
Create a new group of ACs within a building.

##### Request
```json
{
  "group_name": "string",
  "building_id": 0,
  "ac_ids": [0]
}
```

##### Response — `200 OK`
```json
{
  "id": 0,
  "group_name": "string",
  "ac_ids": [0]
}
```

##### Errors
400 Invalid AC id(s) for building, or duplicate group name
422 Validation error

---

#### **Endpoint:** `GET /group/{building_id}`

##### Usage
List all groups (with member AC ids) for a building, for filter selection.

##### Parameter
building_id *
integer
(path)

##### Response — `200 OK`
```json
[
  {
    "id": 0,
    "group_name": "string",
    "ac_ids": [0]
  }
]
```

##### Errors
422 Validation error

---

#### **Endpoint:** `DELETE /group/{group_id}`

##### Usage
Delete a group by id. Only affects the group and its `GroupMember` rows (cascade-deleted) — the underlying ACs are untouched.

##### Parameter
group_id *
integer
(path)

##### Response — `200 OK`
```json
{
  "id": 0,
  "group_name": "string",
  "ac_ids": [0]
}
```

##### Errors
403 Not a member of this building, or insufficient role
404 Group not found

---

## Member Management

### Create Invite

#### **Endpoint:** `POST /invite`
*Requires authentication (Bearer token). Only the building's manager (homeowner/office manager) can create invites. The role granted to the joiner is determined automatically based on building type — no need to specify it.*

##### Usage
Create an invite code for others to join a building.

##### Request
```json
{
  "building_id": 3,
  "invite_type": "reusable",
  "email": null,
  "max_uses": 1,
  "expires_at": "2026-07-11T07:02:08.979Z"
}
```

**Constraints:**
- `building_id`: must reference an existing building
- `invite_type`: must be exactly `"single_use"` or `"reusable"`
- `email`: required if `invite_type` is `"single_use"`; must be omitted/null for `"reusable"`
- `max_uses`: optional, must be > 0; not applicable to `single_use` invites
- `expires_at`: optional; omit for an invite that never expires

##### Response — `200 OK`
```json
{
  "invite_code": "ZDESAC",
  "expires_at": "2026-07-11T07:02:08.979000"
}
```

##### Errors
403 User is not a manager of this building
422 Validation error

---

### List Members

#### **Endpoint:** `GET /building/{building_id}/members`
*Requires authentication (Bearer token). Any active member of the building can view.*

##### Usage
List all members of a building, grouped into a single `manager` and a `members` list. Optionally filter the `members` list with a `search` query param (case-insensitive partial match on username). The manager is always returned regardless of search.

##### Parameters
building_id *
integer
(path)

search
string
(query, optional)

##### Response — `200 OK`
```json
{
  "manager": {
    "id": 8,
    "username": "emanfaiz13"
  },
  "members": [
    {
      "id": 10,
      "username": "ghazia"
    },
    {
      "id": 9,
      "username": "farihakhan"
    }
  ]
}
```

**Example — with `search=fari`:**
```json
{
  "manager": {
    "id": 8,
    "username": "emanfaiz13"
  },
  "members": [
    {
      "id": 9,
      "username": "farihakhan"
    }
  ]
}
```

##### Errors
403 Not a member of this building
422 Validation error

---

### Remove Member

#### **Endpoint:** `DELETE /building/{building_id}/members/{member_id}`
*Requires authentication (Bearer token). Only the building's manager can remove members.*

##### Usage
Remove a member from a building.

##### Parameters
building_id *
integer
(path)

member_id *
integer
(path)

##### Response — `204 No Content`
*No response body.*

##### Errors
400 Cannot remove the building manager or member already removed
403 Only managers can remove members
404 Member not found
422 Validation error


## Statistics Page

*All endpoints below require authentication (Bearer token) and require the caller to be a **Manager** of the building (Tier: Manager only — Members cannot access these).*

### Available Filters

#### **Endpoint:** `GET /stats/available-filters`

##### Usage
Fetch which filters (`1D`/`7D`/`30D`) have enough historical data to be usable for this building, based on how far back its earliest sensor reading goes. Frontend should hide/disable filters not present in the response, and default the selected filter to the last (freshest) one in the list rather than always defaulting to `1D`. An empty list means the building has no sensor readings yet — show a "no data yet" state instead of the filter tabs.

**Availability rule:** `1D` requires at least one reading. `7D` requires the earliest reading to be ≥7 days old. `30D` requires the earliest reading to be ≥30 days old.

##### Parameters
building_id *
integer
(query)

##### Response — `200 OK`
```json
{
  "available_filters": ["1D", "7D"]
}
```

##### Errors
403 Not a member of this building, or insufficient role
422 Validation error

### Summary

#### **Endpoint:** `GET /stats/summary`

##### Usage
Fetch total power usage for the selected period, plus current active/total AC count (active/total count is always "right now" — not affected by the filter).

##### Parameters
building_id *
integer
(query)

filter *
string (`1D` | `7D` | `30D`)
(query)

##### Response — `200 OK`
```json
{
  "total_power_usage": 542.3,
  "active_ac_count": 7,
  "total_ac_count": 12
}
```

##### Errors
403 Not a member of this building, or insufficient role
422 Validation error

---

### Power Consumption Trend

#### **Endpoint:** `GET /stats/trend`

##### Usage
Fetch power consumption over time for a line/bar trend chart. Bucketing depends on `filter`:
- `1D` → 24 hourly points
- `7D` → 7 daily points
- `30D` → 4 weekly points (7-7-7-9 days)

##### Parameters
building_id *
integer
(query)

filter *
string (`1D` | `7D` | `30D`)
(query)

##### Response — `200 OK`
```json
{
  "points": [
    { "label": "00:00", "value": 12.4 },
    { "label": "01:00", "value": 9.8 }
  ]
}
```

##### Errors
403 Not a member of this building, or insufficient role
422 Validation error

---

### Power by Floor

#### **Endpoint:** `GET /stats/by-floor`

##### Usage
Fetch total power usage per floor for the selected period, for a pie chart. `percentage` is each floor's share of the building's total for that period.

##### Parameters
building_id *
integer
(query)

filter *
string (`1D` | `7D` | `30D`)
(query)

##### Response — `200 OK`
```json
{
  "floors": {
    "Ground Floor": { "value": 210.5, "percentage": 38.8 },
    "First Floor": { "value": 331.8, "percentage": 61.2 }
  }
}
```

##### Errors
403 Not a member of this building, or insufficient role
422 Validation error

---

### Usage by Time of Day

#### **Endpoint:** `GET /stats/by-hour`

##### Usage
Fetch average power usage per hour-of-day (0–23) over the selected period, for a 24-bar chart color-coded by intensity. For `7D`/`30D`, `value` is the average across matching hours over all days in the window. `intensity` is `value` normalized against the max hour (0–1), for controlling bar color/saturation directly.

##### Parameters
building_id *
integer
(query)

filter *
string (`1D` | `7D` | `30D`)
(query)

##### Response — `200 OK`
```json
{
  "hours": [
    { "hour": 0, "value": 4.2, "intensity": 0.18 },
    { "hour": 1, "value": 3.9, "intensity": 0.16 }
  ]
}
```

##### Errors
403 Not a member of this building, or insufficient role
422 Validation error

---

### Current vs Previous Comparison

#### **Endpoint:** `GET /stats/comparison`

##### Usage
Compare power usage for the current period against the immediately preceding equivalent period, bucketed for a grouped bar chart. Bucketing depends on `filter`:
- `1D` → 4 buckets (Morning/Afternoon/Evening/Night), today vs yesterday
- `7D` → 7 buckets (Mon–Sun), this week vs last week
- `30D` → 4 buckets (Week 1–4, 7-7-7-9 days), current 30D window vs prior 30D window

##### Parameters
building_id *
integer
(query)

filter *
string (`1D` | `7D` | `30D`)
(query)

##### Response — `200 OK`
```json
{
  "comparisons": [
    { "label": "Morning", "current": 45.2, "previous": 51.0 },
    { "label": "Afternoon", "current": 88.6, "previous": 79.3 }
  ]
}
```

##### Errors
403 Not a member of this building, or insufficient role
422 Validation error


## List Floors

**Page:** Floor Management

**Endpoint:** `GET /floor/{building_id}`

*Requires authentication (Bearer token). Any active member of the building can view (technician, manager, or member). Returns all floors in a building, each with its AC count. Optional search by floor name.*

### Request

**Path parameters:**
- `building_id` (integer, required)

**Query parameters:**
- `search` (string, optional)

### Response — `200 OK`

```json
[
  {
    "id": 1,
    "floor_name": "Ground Floor",
    "building_id": 1,
    "total_acs": 2
  },
  {
    "id": 2,
    "floor_name": "1st Floor",
    "building_id": 1,
    "total_acs": 

[
  {
    "id": 0,
    "user_id": 0,
    "ac_ids": [0],
    "schedule_name": "string",
    "days_of_week": [0],
    "start_time": "09:19:11.365Z",
    "end_time": "09:19:11.365Z",
    "is_power_on": true,
    "temperature": 0,
    "fan_speed": "string",
    "mode": "string",
    "eco_mode": true,
    "is_active": true,
    "created_at": "2026-07-20T09:19:11.365Z"
  }
]
```

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |


## Floor Metrics

**Page:** Floor Management

**Endpoint:** `GET /floor/{floor_id}/metrics`

*Requires authentication (Bearer token). Any active member of the building can view. Returns AC counts (total/active/idle) and average temperature for a single floor. `active` means the AC's settings show `is_power_on: true`; everything else (including ACs with no settings yet) counts as idle. `avg_temperature` is `null` if the floor has no ACs with settings.*

### Request

**Path parameters:**
- `floor_id` (integer, required)

### Response — `200 OK`

```json
{
  "total_acs": 2,
  "active_acs": 0,
  "idle_acs": 2,
  "avg_temperature": 16
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | Floor not found |


## Create Floor

**Page:** Floor Management

**Endpoint:** `POST /floor`

*Requires authentication (Bearer token). Only the building's manager (homeowner/officemanager) can create floors. Floor names must be unique within a building.*

### Request

```json
{
  "building_id": 1,
  "floor_name": "Executive floor"
}
```

**Constraints:**
- `building_id`: must reference an existing building
- `floor_name`: 1–50 chars, must be unique within the building

### Response — `201 Created`

```json
{
  "id": 8,
  "floor_name": "Executive floor",
  "building_id": 1
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 400 | A floor with this name already exists in this building |
| 403 | Insufficient permissions |
| 422 | Validation error |


## Delete Floor

**Page:** Floor Management

**Endpoint:** `DELETE /floor/{floor_id}`

*Requires authentication (Bearer token). Only the building's manager can delete. Deleting a floor also deletes every AC registered on it (cascade) — this is irreversible and not blocked, since ACs cannot exist without a floor.*

### Request

**Path parameters:**
- `floor_id` (integer, required)

### Response — `204 No Content`

*No response body.*

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | Floor not found |
##### Errors
422 Validation error

---
## List Schedules

**Page:** Schedule Management

**Endpoint:** `GET /schedule/{building_id}`

*Requires authentication (Bearer token). Available to both Manager and Member. Returns every schedule that applies to at least one AC in this building.*

### Request

**Path parameters:**
- `building_id` (integer, required)

### Response — `200 OK`

```json
[
  {
    "id": 7,
    "user_id": 2,
    "ac_ids": [4, 5, 6],
    "schedule_name": "Office cooldown",
    "days_of_week": [1, 2, 3, 4, 5],
    "start_time": "09:00:00",
    "end_time": "12:00:00",
    "is_power_on": true,
    "temperature": 26.0,
    "fan_speed": "auto",
    "mode": "cool",
    "eco_mode": false,
    "is_active": true,
    "created_at": "2026-07-20T09:19:11.365"
  }
]
```

### Errors

| Status | Meaning |
|--------|---------|
| 422 | Validation error |


## Create Schedule

**Page:** Schedule Management

**Endpoint:** `POST /schedule`

*Requires authentication (Bearer token). Manager only. Targets one or more ACs — pass a single AC's id, every AC on a floor, or every AC in a group as a flat `ac_ids` list. All ac_ids must belong to the same building.*

### Request

```json
{
  "ac_ids": [4, 5, 6],
  "schedule_name": "Office cooldown",
  "days_of_week": [1, 2, 3, 4, 5],
  "start_time": "09:00:00",
  "end_time": "12:00:00",
  "is_power_on": false,
  "temperature": 24,
  "fan_speed": "auto",
  "mode": "cool",
  "eco_mode": false
}
```

**Constraints:**
- `ac_ids`: required, at least 1 id
- `schedule_name`: 1–100 chars
- `days_of_week`: optional, array of ints (0–6)
- `start_time` / `end_time`: plain time (`HH:MM:SS`, no timezone), `end_time` must be after `start_time`
- `temperature`: 16.0–32.0, step 0.5
- `fan_speed`: `"auto"` | `"low"` | `"medium"` | `"high"`
- `mode`: `"cool"` | `"heat"` | `"fan"` | `"dry"` | `"auto"`

### Response — `200 OK`

```json
{
  "id": 7,
  "user_id": 2,
  "ac_ids": [4, 5, 6],
  "schedule_name": "Office cooldown",
  "days_of_week": [1, 2, 3, 4, 5],
  "start_time": "09:00:00",
  "end_time": "12:00:00",
  "is_power_on": true,
  "temperature": 24.0,
  "fan_speed": "auto",
  "mode": "cool",
  "eco_mode": false,
  "is_active": true,
  "created_at": "2026-07-20T09:24:35.158"
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 400 | All ac_ids must belong to the same building |
| 403 | Insufficient permissions |
| 404 | One or more AC ids not found |
| 422 | Validation error |


## Update Schedule

**Page:** Schedule Management

**Endpoint:** `PATCH /schedule/{schedule_id}`

*Requires authentication (Bearer token). Manager only. Partial update — only send fields being changed. `ac_ids` can be changed too, but the new set must still belong to the same building the schedule currently belongs to.*

### Request

**Path parameters:**
- `schedule_id` (integer, required)

**Body:**
```json
{
  "ac_ids": [4, 5],
  "schedule_name": "string",
  "days_of_week": [1, 2, 3],
  "start_time": "09:00:00",
  "end_time": "12:00:00",
  "is_power_on": true,
  "temperature": 16,
  "fan_speed": "auto",
  "mode": "cool",
  "eco_mode": true,
  "is_active": true
}
```

**Constraints:** same field constraints as Create. All fields optional — only send what's changing.

### Response — `200 OK`

```json
{
  "id": 7,
  "user_id": 2,
  "ac_ids": [4, 5],
  "schedule_name": "Office cooldown",
  "days_of_week": [1, 2, 3],
  "start_time": "09:00:00",
  "end_time": "12:00:00",
  "is_power_on": true,
  "temperature": 16.0,
  "fan_speed": "auto",
  "mode": "cool",
  "eco_mode": true,
  "is_active": true,
  "created_at": "2026-07-20T09:24:35.172"
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 400 | All ac_ids must belong to the same building |
| 403 | Insufficient permissions |
| 404 | Schedule or AC not found |
| 422 | Validation error |


## Delete Schedule

**Page:** Schedule Management

**Endpoint:** `DELETE /schedule/{schedule_id}`

*Requires authentication (Bearer token). Manager only.*

### Request

**Path parameters:**
- `schedule_id` (integer, required)

### Response — `204 No Content`

*No response body.*

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | Schedule not found |
| 422 | Validation error |


# API Reference — Floor Management & Schedule Pages (Reformatted)

## Floor Management Page

### List Floors

**Page:** Floor Management

**Endpoint:** `GET /floor/{building_id}`

*Requires authentication (Bearer token). Any active member of the building can view (technician, manager, or member). Returns all floors in a building, each with its AC count. Optional search by floor name.*

#### Request

**Path parameters:**
- `building_id` (integer, required)

**Query parameters:**
- `search` (string, optional)

#### Response — `200 OK`

```json
[
  {
    "id": 1,
    "floor_name": "Ground Floor",
    "building_id": 1,
    "total_acs": 2
  },
  {
    "id": 2,
    "floor_name": "1st Floor",
    "building_id": 1,
    "total_acs": 3
  }
]
```

#### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |

---

### Floor Metrics

**Page:** Floor Management

**Endpoint:** `GET /floor/{floor_id}/metrics`

*Requires authentication (Bearer token). Any active member of the building can view. Returns AC counts (total/active/idle) and average temperature for a single floor. `active` means the AC's settings show `is_power_on: true`; everything else (including ACs with no settings yet) counts as idle. `avg_temperature` is `null` if the floor has no ACs with settings.*

#### Request

**Path parameters:**
- `floor_id` (integer, required)

#### Response — `200 OK`

```json
{
  "total_acs": 2,
  "active_acs": 0,
  "idle_acs": 2,
  "avg_temperature": 16
}
```

#### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | Floor not found |

---

### Create Floor

**Page:** Floor Management

**Endpoint:** `POST /floor`

*Requires authentication (Bearer token). Only the building's manager (homeowner/officemanager) can create floors. Floor names must be unique within a building.*

#### Request

```json
{
  "building_id": 1,
  "floor_name": "Executive floor"
}
```

**Constraints:**
- `building_id`: must reference an existing building
- `floor_name`: 1–50 chars, must be unique within the building

#### Response — `201 Created`

```json
{
  "id": 8,
  "floor_name": "Executive floor",
  "building_id": 1
}
```

#### Errors

| Status | Meaning |
|--------|---------|
| 400 | A floor with this name already exists in this building |
| 403 | Insufficient permissions |
| 422 | Validation error |

---

### Delete Floor

**Page:** Floor Management

**Endpoint:** `DELETE /floor/{floor_id}`

*Requires authentication (Bearer token). Only the building's manager can delete. Deleting a floor also deletes every AC registered on it (cascade) — this is irreversible and not blocked, since ACs cannot exist without a floor.*

#### Request

**Path parameters:**
- `floor_id` (integer, required)

#### Response — `204 No Content`

*No response body.*

#### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | Floor not found |

---

### List AC

**Page:** Floor Management

**Endpoint:** `GET /ac/floor/{floor_id}`

*Requires authentication (Bearer token). Any active member of the building can view. List all ACs on a given floor. Optional search by device name.*

#### Request

**Path parameters:**
- `floor_id` (integer, required)

**Query parameters:**
- `search` (string, optional)

#### Response — `200 OK`

```json
[
  {
    "id": 0,
    "device_name": "string",
    "brand": "string",
    "model": "string",
    "floor_id": 0,
    "is_power_on": true,
    "temperature": 0
  }
]
```

#### Errors

| Status | Meaning |
|--------|---------|
| 422 | Validation error |

---

### Create AC

**Page:** Floor Management

**Endpoint:** `POST /ac`

*Requires authentication (Bearer token). Manager (or technician) only. Register a new AC on a floor.*

#### Request

```json
{
  "floor_id": 0,
  "device_name": "string",
  "brand": "string",
  "model": "string"
}
```

#### Response — `200 OK`

```json
{
  "id": 0,
  "device_name": "string",
  "brand": "string",
  "model": "string",
  "floor_id": 0,
  "is_power_on": true,
  "temperature": 0
}
```

#### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | Floor not found |
| 422 | Validation error |

---

### Update AC

**Page:** Floor Management

**Endpoint:** `PATCH /ac/{ac_id}`

*Requires authentication (Bearer token). Manager (or technician) only. Update an AC's `device_name`, `brand`, and/or `model`.*

#### Request

**Path parameters:**
- `ac_id` (integer, required)

**Body:**
```json
{
  "device_name": "string",
  "brand": "string",
  "model": "string"
}
```

#### Response — `200 OK`

```json
{
  "id": 0,
  "device_name": "string",
  "brand": "string",
  "model": "string",
  "floor_id": 0,
  "is_power_on": true,
  "temperature": 0
}
```

#### Errors

| Status | Meaning |
|--------|---------|
| 400 | An AC with this name already exists on this floor |
| 403 | Insufficient permissions |
| 404 | AC not found |
| 422 | Validation error |

---

### Delete AC

**Page:** Floor Management

**Endpoint:** `DELETE /ac/{ac_id}`

*Requires authentication (Bearer token). Manager (or technician) only. Delete an AC.*

#### Request

**Path parameters:**
- `ac_id` (integer, required)

#### Response — `204 No Content`

*No response body.*

#### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | AC not found |
| 422 | Validation error |

---

## Schedule Page

### List Schedules

**Page:** Schedule

**Endpoint:** `GET /schedule/{building_id}`

*Requires authentication (Bearer token). Available to both Manager and Member. List all schedules applying to any AC in this building.*

#### Request

**Path parameters:**
- `building_id` (integer, required)

#### Response — `200 OK`

```json
[
  {
    "id": 0,
    "user_id": 0,
    "ac_ids": [0],
    "schedule_name": "string",
    "days_of_week": [0],
    "start_time": "09:19:11.365Z",
    "end_time": "09:19:11.365Z",
    "is_power_on": true,
    "temperature": 0,
    "fan_speed": "string",
    "mode": "string",
    "eco_mode": true,
    "is_active": true,
    "created_at": "2026-07-20T09:19:11.365Z"
  }
]
```

#### Errors

| Status | Meaning |
|--------|---------|
| 422 | Validation error |

---

### Create Schedule

**Page:** Schedule

**Endpoint:** `POST /schedule`

*Requires authentication (Bearer token). Manager only. Create a schedule targeting one or more ACs.*

#### Request

```json
{
  "ac_ids": [0],
  "schedule_name": "string",
  "days_of_week": [0],
  "start_time": "09:22:42.933Z",
  "end_time": "09:22:42.933Z",
  "is_power_on": false,
  "temperature": 24,
  "fan_speed": "auto",
  "mode": "cool",
  "eco_mode": false
}
```

#### Response — `200 OK`

```json
{
  "id": 0,
  "user_id": 0,
  "ac_ids": [0],
  "schedule_name": "string",
  "days_of_week": [0],
  "start_time": "09:24:35.158Z",
  "end_time": "09:24:35.158Z",
  "is_power_on": true,
  "temperature": 0,
  "fan_speed": "string",
  "mode": "string",
  "eco_mode": true,
  "is_active": true,
  "created_at": "2026-07-20T09:24:35.158Z"
}
```

#### Errors

| Status | Meaning |
|--------|---------|
| 400 | All ac_ids must belong to the same building |
| 403 | Insufficient permissions |
| 404 | One or more AC ids not found |
| 422 | Validation error |

---

### Update Schedule

**Page:** Schedule

**Endpoint:** `PATCH /schedule/{schedule_id}`

*Requires authentication (Bearer token). Manager only. Edit an existing schedule.*

#### Request

**Path parameters:**
- `schedule_id` (integer, required)

**Body:**
```json
{
  "ac_ids": [0],
  "schedule_name": "string",
  "days_of_week": [0],
  "start_time": "09:24:35.168Z",
  "end_time": "09:24:35.168Z",
  "is_power_on": true,
  "temperature": 16,
  "fan_speed": "auto",
  "mode": "cool",
  "eco_mode": true,
  "is_active": true
}
```

#### Response — `200 OK`

```json
{
  "id": 0,
  "user_id": 0,
  "ac_ids": [0],
  "schedule_name": "string",
  "days_of_week": [0],
  "start_time": "09:24:35.172Z",
  "end_time": "09:24:35.172Z",
  "is_power_on": true,
  "temperature": 0,
  "fan_speed": "string",
  "mode": "string",
  "eco_mode": true,
  "is_active": true,
  "created_at": "2026-07-20T09:24:35.172Z"
}
```

#### Errors

| Status | Meaning |
|--------|---------|
| 400 | All ac_ids must belong to the same building |
| 403 | Insufficient permissions |
| 404 | Schedule or AC not found |
| 422 | Validation error |

---

### Delete Schedule

**Page:** Schedule

**Endpoint:** `DELETE /schedule/{schedule_id}`

*Requires authentication (Bearer token). Manager only. Delete a schedule.*

#### Request

**Path parameters:**
- `schedule_id` (integer, required)

#### Response — `204 No Content`

*No response body.*

#### Errors

| Status | Meaning |
|--------|---------|
| 403 | Insufficient permissions |
| 404 | Schedule not found |
| 422 | Validation error |

## Create Technician

**Page:** Admin — Technician Management

**Endpoint:** `POST /technician`

*Requires authentication (Bearer token). Admin only. No building membership is created for the new technician account.*

### Request

```json
{
  "username": "technician1",
  "email": "tech1@gmail.com",
  "password": "TechPass123!",
  "confirm_password": "TechPass123!"
}
```

**Constraints:**
- `username`: 3–50 chars, letters/numbers/underscores only
- `email`: valid email format
- `password`: 8–100 chars, must contain uppercase, lowercase, number, special character
- `confirm_password`: must match `password`

### Response — `201 Created`

```json
{
  "id": 19,
  "username": "technician1",
  "email": "tech1@gmail.com",
  "created_at": "2026-07-23T09:35:09.372625"
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 400 | Email already registered or username already taken |
| 403 | Admin access required |
| 422 | Validation error |


## List Technicians

**Page:** Admin — Technician Management

**Endpoint:** `GET /technician`

*Requires authentication (Bearer token). Admin only. Optional search by username.*

### Request

**Query parameters:**
- `search` (string, optional)

**Example — no search:**
### Response — `200 OK`

```json
[
  {
    "id": 19,
    "username": "technician1",
    "email": "tech1@gmail.com",
    "created_at": "2026-07-23T09:35:09.372625"
  },
  {
    "id": 21,
    "username": "technician2",
    "email": "tech2@gmail.com",
    "created_at": "2026-07-23T09:40:11.001800"
  }
]
```

**Example — with search:**
### Response — `200 OK`

```json
[
  {
    "id": 19,
    "username": "technician1",
    "email": "tech1@gmail.com",
    "created_at": "2026-07-23T09:35:09.372625"
  }
]
```

### Errors

| Status | Meaning |
|--------|---------|
| 422 | Validation error |


## Update Technician

**Page:** Admin — Technician Management

**Endpoint:** `PATCH /technician/{technician_id}`

*Requires authentication (Bearer token). Admin only. Partial update — only send fields being changed. If either `password` or `confirm_password` is provided, both must be provided together and must match.*

### Request

**Path parameters:**
- `technician_id` (integer, required)

**Body:**
```json
{
  "username": "tech2",
  "email": "tech2@gmail.com",
  "password": "Tech1Pass123!",
  "confirm_password": "Tech1Pass123!"
}
```

**Constraints:** same field constraints as Create. All fields optional.

### Response — `200 OK`

```json
{
  "id": 21,
  "username": "tech2",
  "email": "tech2@gmail.com",
  "created_at": "2026-07-23T09:40:11.001800"
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 400 | Email already registered or username already taken |
| 403 | Admin access required |
| 404 | Technician not found |
| 422 | Validation error |


## Delete Technician

**Page:** Admin — Technician Management

**Endpoint:** `DELETE /technician/{technician_id}`

*Requires authentication (Bearer token). Admin only.*

### Request

**Path parameters:**
- `technician_id` (integer, required)

### Response — `204 No Content`

*No response body.*

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Admin access required |
| 404 | Technician not found |
| 422 | Validation error |


## Device Analytics

**Page:** Admin — Device Monitor

**Endpoint:** `GET /analytics/devices`

*Requires authentication (Bearer token). Admin only. Returns total/online device counts and today's summed energy usage across all devices.*

### Request

No parameters.

### Response — `200 OK`

```json
{
  "total_devices": 9,
  "online_devices": 7,
  "today_energy_usage": 0
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Admin access required |


## Weekly Energy

**Page:** Admin — Device Monitor

**Endpoint:** `GET /analytics/devices/weekly`

*Requires authentication (Bearer token). Admin only. Returns per-day energy totals for the last 7 days (for the bar chart), plus average/peak/lowest for the week.*

### Request

No parameters.

### Response — `200 OK`

```json
{
  "daily_breakdown": [
    { "date": "2026-07-17", "consumption": 0.64 },
    { "date": "2026-07-18", "consumption": 0.6 },
    { "date": "2026-07-19", "consumption": 0.6 },
    { "date": "2026-07-20", "consumption": 0.61 },
    { "date": "2026-07-21", "consumption": 0.57 },
    { "date": "2026-07-22", "consumption": 0.22 },
    { "date": "2026-07-23", "consumption": 0 }
  ],
  "average_daily_consumption": 0.46,
  "peak_usage_day": { "date": "2026-07-17", "consumption": 0.64 },
  "lowest_usage_day": { "date": "2026-07-23", "consumption": 0 }
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Admin access required |


## User Analytics

**Page:** Admin — Device Monitor

**Endpoint:** `GET /analytics/users`

*Requires authentication (Bearer token). Admin only. Returns new-user signup counts per month, for the current calendar year (January through the current month). `growth_percentage` compares the two most recent months; `null` if there's no prior-month data to compare against.*

### Request

No parameters.

### Response — `200 OK`

```json
{
  "points": [
    { "label": "Jan", "count": 0 },
    { "label": "Feb", "count": 0 },
    { "label": "Mar", "count": 0 },
    { "label": "Apr", "count": 0 },
    { "label": "May", "count": 0 },
    { "label": "Jun", "count": 0 },
    { "label": "Jul", "count": 23 }
  ],
  "growth_percentage": null
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 403 | Admin access required |


## Get Logs

**Page:** Admin — Logs

**Endpoint:** `GET /logs/{log_type}`

*Requires authentication (Bearer token). Admin only. `log_type` is one of `app`, `auth`, `device`, `error`, `scheduler`. Returns most-recent-first, optionally filtered by level and/or search text. Multi-line entries (e.g. tracebacks) are grouped under their originating timestamped line, not split into separate entries.*

### Request

**Path parameters:**
- `log_type` (string, required) — `app` | `auth` | `device` | `error` | `scheduler`

**Query parameters:**
- `limit` (integer, optional, default 100)
- `level` (string, optional) — e.g. `INFO`, `WARNING`, `ERROR`
- `search` (string, optional)

**Example:**

### Response — `200 OK`

```json
{
  "log_type": "app",
  "entries": [
    {
      "timestamp": "2026-07-23 15:21:59,125",
      "level": "INFO",
      "name": "routers.logs",
      "message": "Admin 1 viewed app logs (10 entries)"
    },
    {
      "timestamp": "2026-07-23 15:19:17,538",
      "level": "INFO",
      "name": "routers.analytics",
      "message": "Admin 1 viewed user analytics"
    },
    {
      "timestamp": "2026-07-23 15:18:16,907",
      "level": "INFO",
      "name": "routers.analytics",
      "message": "Admin 1 viewed weekly energy breakdown"
    }
  ]
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 404 | Unknown log type |
| 422 | Validation error |