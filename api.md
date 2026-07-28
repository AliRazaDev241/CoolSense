# API Reference

## Authentication Page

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
400 Email already registered, 400 Username already taken, 422 Validation error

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
401 Invalid email or password, 422 Validation error

---

### Get Current User

#### **Endpoint:** `GET /auth/me`
*Requires authentication (Bearer token).*

##### Usage
Returns the logged-in user's identity plus their role tier and building.

##### Request
No parameters.

##### Response — `200 OK`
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

##### Errors
401 Not authenticated / invalid or expired token

---

## Onboarding Page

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
  "address": "A-19 block B",
  "city": "Karachi",
  "country": "Pakistan"
}
```

##### Response — `200 OK`
```json
{
  "id": 1,
  "type": "home",
  "name": "Home Sweet Home"
}
```

##### Errors
422 Validation error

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
400 Invalid, expired, or fully used invite code, 422 Validation error

---

### Get My Role

#### **Endpoint:** `GET /building/{building_id}/my-role`
*Requires authentication (Bearer token).*

##### Usage
Fetch the current user's role tier and specific role name for a building.

##### Parameter
`building_id` (path)

##### Response — `200 OK`
```json
{
  "tier": "manager",
  "role_name": "homeowner"
}
```

##### Errors
403 Not a member of this building

---

## Dashboard Page

### Get Settings Aggregate (Remote Feature)

#### **Endpoint:** `GET /ACsettings/bulk`
*Requires authentication (Bearer token).*

##### Usage
Fetch aggregated settings for one or more ACs.

##### Parameter
`ac_ids` (query array)

##### Response — `200 OK`
```json
{
  "is_power_on": { "value": true, "is_mixed": false },
  "temperature": { "value": 24.0, "is_mixed": false },
  "fan_speed": { "value": "auto", "is_mixed": false },
  "mode": { "value": "cool", "is_mixed": false },
  "swing_enabled": { "value": false, "is_mixed": false },
  "eco_mode": { "value": false, "is_mixed": false },
  "temperature_anchor": 24.0
}
```

##### Errors
403 Not a member, 404 AC not found, 422 Validation error

---

### Get Single AC Setting

#### **Endpoint:** `GET /ACsettings/{ac_id}`
*Requires authentication (Bearer token).*

##### Usage
Fetch current settings for a single AC.

##### Parameter
`ac_id` (path)

##### Response — `200 OK`
```json
{
  "id": 1,
  "ac_id": 1,
  "is_power_on": true,
  "temperature": 24.0,
  "fan_speed": "auto",
  "mode": "cool",
  "swing_enabled": false,
  "eco_mode": false,
  "changed_at": "2026-07-09T18:25:54.344Z"
}
```

---

### Bulk Settings Update

#### **Endpoint:** `PATCH /ACsettings/bulk`
*Requires authentication (Bearer token).*

##### Usage
Apply an AC settings change to one or more ACs at once.

##### Request
```json
{
  "ac_ids": [1],
  "is_power_on": true,
  "temperature": 24.0,
  "fan_speed": "auto",
  "mode": "cool",
  "swing_enabled": false,
  "eco_mode": false
}
```

##### Response — `200 OK`
```json
{
  "updated": [
    {
      "id": 1,
      "ac_id": 1,
      "is_power_on": true,
      "temperature": 24.0,
      "fan_speed": "auto",
      "mode": "cool",
      "swing_enabled": false,
      "eco_mode": false,
      "changed_at": "2026-07-09T18:25:54.344Z"
    }
  ]
}
```

##### Errors
400 AC ids span more than one building, 403 Not a member, 404 Not found

---

### Get Sensor Readings

#### **Endpoint:** `GET /sensor_readings`
*Requires authentication (Bearer token).*

##### Usage
Fetch sensor readings for one or more ACs. Averaged or summed across provided AC IDs.

##### Parameter
`ac_ids` (query array)

##### Response — `200 OK`
```json
{
  "surrounding_temperature": 26.5,
  "room_humidity": 45.0,
  "power_usage": 1500.0,
  "current_consumption": 7.5,
  "voltage": 220.0,
  "hardware_power_on": { "value": true, "is_mixed": false },
  "ac_count": 1,
  "timestamp": "2026-07-09T18:23:44.005Z"
}
```

---

### List Floors (Filter Feature)

#### **Endpoint:** `GET /floor/{building_id}`
*Requires authentication (Bearer token).*

##### Usage
List all floors in a building.

##### Parameter
`building_id` (path)

##### Response — `200 OK`
```json
[
  {
    "id": 1,
    "floor_name": "Ground Floor",
    "building_id": 1,
    "total_acs": 3
  }
]
```

---

### List ACs on Floor

#### **Endpoint:** `GET /ac/floor/{floor_id}`
*Requires authentication (Bearer token).*

##### Usage
List all ACs on a given floor.

##### Parameter
`floor_id` (path)

##### Response — `200 OK`
```json
[
  {
    "id": 1,
    "device_name": "Living Room AC",
    "brand": "Samsung",
    "model": "AR18",
    "floor_id": 1,
    "is_power_on": true,
    "temperature": 24.0
  }
]
```

---

### Create Group

#### **Endpoint:** `POST /group/create`
*Requires authentication (Bearer token).*

##### Usage
Create a new group of ACs within a building.

##### Request
```json
{
  "group_name": "All ACs",
  "building_id": 1,
  "ac_ids": [1, 2]
}
```

##### Response — `200 OK`
```json
{
  "id": 1,
  "group_name": "All ACs",
  "ac_ids": [1, 2]
}
```

---

### List Groups

#### **Endpoint:** `GET /group/{building_id}`
*Requires authentication (Bearer token).*

##### Usage
List all groups (with member AC ids) for a building, for filter selection.

##### Parameter
`building_id` (path)

##### Response — `200 OK`
```json
[
  {
    "id": 1,
    "group_name": "All ACs",
    "ac_ids": [1, 2]
  }
]
```

---

### Delete Group

#### **Endpoint:** `DELETE /group/{group_id}`
*Requires authentication (Bearer token).*

##### Usage
Delete a group by id.

##### Parameter
`group_id` (path)

##### Response — `200 OK`
*(Returns deleted group data)*

---

## Floor Management Page

### Create Floor

#### **Endpoint:** `POST /floor/`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Create a new floor in a building.

##### Request
```json
{
  "building_id": 1,
  "floor_name": "First Floor"
}
```

##### Response — `200 OK`
*(Returns created floor data)*

---

### Delete Floor

#### **Endpoint:** `DELETE /floor/{floor_id}`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Delete a floor and cascade-delete its ACs.

##### Parameter
`floor_id` (path)

---

### Floor Metrics

#### **Endpoint:** `GET /floor/{floor_id}/metrics`
*Requires authentication (Bearer token).*

##### Usage
Get active/idle count and average temperature for a specific floor.

##### Parameter
`floor_id` (path)

---

### Create AC

#### **Endpoint:** `POST /ac/`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Register a new AC to a floor.

##### Request
```json
{
  "floor_id": 1,
  "device_name": "Master Bedroom",
  "brand": "LG",
  "model": "Dual Inverter"
}
```

---

### Update AC

#### **Endpoint:** `PATCH /ac/{ac_id}`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Update name, brand, or model for an AC.

##### Parameter
`ac_id` (path)

---

### Delete AC

#### **Endpoint:** `DELETE /ac/{ac_id}`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Delete an AC.

##### Parameter
`ac_id` (path)

---

## Members Page

### Create Invite

#### **Endpoint:** `POST /invite`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Create an invite code for others to join a building.

##### Request
```json
{
  "building_id": 1,
  "invite_type": "reusable",
  "max_uses": 5,
  "expires_at": "2026-12-31T23:59:59Z"
}
```

---

### List Invites

#### **Endpoint:** `GET /invite`
*Requires authentication (Bearer token). Manager only.*

##### Usage
List active invites for a building (passed via query).

##### Parameter
`building_id` (query)

---

### List Members

#### **Endpoint:** `GET /building/{building_id}/members`
*Requires authentication (Bearer token).*

##### Usage
List all members of a building, grouped into a single manager and a members list.

##### Parameter
`building_id` (path)
`search` (query, optional)

---

### Remove Member

#### **Endpoint:** `DELETE /building/{building_id}/members/{member_id}`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Remove a member from a building.

##### Parameters
`building_id` (path)
`member_id` (path)

---

## Schedule Page

### Create Schedule

#### **Endpoint:** `POST /schedule/`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Create a new automated schedule for one or more ACs.

##### Request
```json
{
  "ac_ids": [1, 2],
  "schedule_name": "Morning Cooling",
  "days_of_week": [0, 1, 2, 3, 4],
  "start_time": "08:00:00",
  "end_time": "10:00:00",
  "is_power_on": true,
  "temperature": 22.0,
  "fan_speed": "auto",
  "mode": "cool",
  "eco_mode": true
}
```

---

### List Schedules

#### **Endpoint:** `GET /schedule/{building_id}`
*Requires authentication (Bearer token).*

##### Usage
List schedules configured for a building.

##### Parameter
`building_id` (path)

---

### Update Schedule

#### **Endpoint:** `PATCH /schedule/{schedule_id}`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Modify an existing schedule.

##### Parameter
`schedule_id` (path)

---

### Delete Schedule

#### **Endpoint:** `DELETE /schedule/{schedule_id}`
*Requires authentication (Bearer token). Manager only.*

##### Usage
Delete a schedule.

##### Parameter
`schedule_id` (path)

---

## Stats Page

### Available Filters

#### **Endpoint:** `GET /stats/available-filters`
*Manager only.*

##### Usage
Fetch which filters (1D/7D/30D) have enough historical data to be usable.

##### Parameter
`building_id` (query)

---

### Summary

#### **Endpoint:** `GET /stats/summary`
*Manager only.*

##### Usage
Fetch total power usage for the selected period, plus current active/total AC count.

##### Parameters
`building_id` (query)
`filter` (query: 1D | 7D | 30D)

---

### Power History

#### **Endpoint:** `GET /stats/power/history`
*Manager only.*

##### Usage
Get trend points for energy consumption.

##### Parameters
`building_id` (query)
`filter` (query: 1D | 7D | 30D)

---

### Power Distribution

#### **Endpoint:** `GET /stats/power/distribution`
*Manager only.*

##### Usage
Get power usage distributed across floors.

##### Parameters
`building_id` (query)
`filter` (query: 1D | 7D | 30D)

---

### Active Devices

#### **Endpoint:** `GET /stats/devices/active`
*Manager only.*

##### Usage
Get hourly usage intensity data.

##### Parameters
`building_id` (query)
`filter` (query: 1D | 7D | 30D)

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