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

### List Active Invite

#### **Endpoint:** `GET /invite`
*Requires authentication (Bearer token). Manager only.*

##### Usage
List active invites for a building (passed via query).

##### Parameter
`building_id` (query)

#### Response Body
``` json
{
  "invite_code": "AOKV82",
  "expires_at": null,
  "invite_type": "reusable",
  "email": null,
  "max_uses": 10,
  "used_by": []
}
```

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

### List Schedules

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

### Trend

#### **Endpoint:** `GET /stats/trend`
*Requires authentication (Bearer token).*

##### Usage
Get trend points for energy consumption.

##### Request
**Query parameters:**
- `building_id` (integer, required)
- `filter` (string: 1D | 7D | 30D, required)

##### Response — `200 OK`
```json
{
  "points": [
    {
      "label": "string",
      "value": 0.0
    }
  ]
}
```

##### Errors
403 Not a member of this building, or insufficient role, 422 Validation error

---

### By Floor

#### **Endpoint:** `GET /stats/by-floor`
*Requires authentication (Bearer token).*

##### Usage
Get power usage distributed across floors.

##### Request
**Query parameters:**
- `building_id` (integer, required)
- `filter` (string: 1D | 7D | 30D, required)

##### Response — `200 OK`
```json
{
  "floors": {
    "string": {
      "value": 0.0,
      "percentage": 0.0
    }
  }
}
```

##### Errors
403 Not a member of this building, or insufficient role, 422 Validation error

---

### By Hour

#### **Endpoint:** `GET /stats/by-hour`
*Requires authentication (Bearer token).*

##### Usage
Get hourly usage intensity data.

##### Request
**Query parameters:**
- `building_id` (integer, required)
- `filter` (string: 1D | 7D | 30D, required)

##### Response — `200 OK`
```json
{
  "hours": [
    {
      "hour": 0,
      "value": 0.0,
      "intensity": 0.0
    }
  ]
}
```

##### Errors
403 Not a member of this building, or insufficient role, 422 Validation error

---

### Comparison

#### **Endpoint:** `GET /stats/comparison`
*Requires authentication (Bearer token).*

##### Usage
Fetch stats comparison for current vs previous period.

##### Request
**Query parameters:**
- `building_id` (integer, required)
- `filter` (string: 1D | 7D | 30D, required)

##### Response — `200 OK`
```json
{
  "comparisons": [
    {
      "label": "string",
      "current": 0.0,
      "previous": 0.0
    }
  ]
}
```

##### Errors
403 Not a member of this building, or insufficient role, 422 Validation error

---

## Admin / System Settings Page

### Device Analytics

#### **Endpoint:** `GET /analytics/devices`
*Admin only.*

##### Usage
Total devices, online devices, and today's energy usage.

##### Request
No parameters.

##### Response — `200 OK`
```json
{
  "total_devices": 0,
  "online_devices": 0,
  "today_energy_usage": 0.0
}
```

##### Errors
401 Not authenticated, 403 Admin access required

---

### Weekly Energy

#### **Endpoint:** `GET /analytics/devices/weekly`
*Admin only.*

##### Usage
Per-day energy totals (last 7 days) plus average/peak/lowest for the week.

##### Request
No parameters.

##### Response — `200 OK`
```json
{
  "daily_breakdown": [
    {
      "date": "string",
      "consumption": 0.0
    }
  ],
  "average_daily_consumption": 0.0,
  "peak_usage_day": {
    "date": "string",
    "consumption": 0.0
  },
  "lowest_usage_day": {
    "date": "string",
    "consumption": 0.0
  }
}
```

##### Errors
401 Not authenticated, 403 Admin access required

---

### User Analytics

#### **Endpoint:** `GET /analytics/users`
*Admin only.*

##### Usage
Monthly new-user growth, last 7 months.

##### Request
No parameters.

##### Response — `200 OK`
```json
{
  "points": [
    {
      "label": "string",
      "count": 0
    }
  ],
  "growth_percentage": 0.0
}
```

##### Errors
401 Not authenticated, 403 Admin access required

---

### List Technicians

#### **Endpoint:** `GET /technician`
*Admin only.*

##### Usage
List all technician accounts. Optional search by username or email.

##### Request
**Query parameters:**
- `search` (string, optional)

##### Response — `200 OK`
```json
[
  {
    "id": 0,
    "username": "string",
    "email": "string",
    "created_at": "2026-07-06T15:45:06.671097"
  }
]
```

##### Errors
401 Not authenticated, 403 Admin access required, 422 Validation error

---

### Create Technician

#### **Endpoint:** `POST /technician`
*Admin only.*

##### Usage
Create a new technician account. No building membership is assigned.

##### Request
```json
{
  "username": "string",
  "email": "user@example.com",
  "password": "string",
  "confirm_password": "string"
}
```

##### Response — `201 Created`
```json
{
  "id": 0,
  "username": "string",
  "email": "user@example.com",
  "created_at": "2026-07-06T15:45:06.671097"
}
```

##### Errors
400 Email already registered or username already taken, 403 Admin access required, 422 Validation error

---

### Update Technician

#### **Endpoint:** `PATCH /technician/{technician_id}`
*Admin only.*

##### Usage
Edit a technician's account.

##### Request
**Path parameters:**
- `technician_id` (integer, required)

**Body:**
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
  "id": 0,
  "username": "string",
  "email": "user@example.com",
  "created_at": "2026-07-06T15:45:06.671097"
}
```

##### Errors
400 Email already registered or username already taken, 403 Admin access required, 404 Technician not found, 422 Validation error

---

### Delete Technician

#### **Endpoint:** `DELETE /technician/{technician_id}`
*Admin only.*

##### Usage
Delete a technician account.

##### Request
**Path parameters:**
- `technician_id` (integer, required)

##### Response — `204 No Content`
*No response body.*

##### Errors
403 Admin access required, 404 Technician not found, 422 Validation error

---

### View Logs

#### **Endpoint:** `GET /logs/{log_type}`
*Admin only.*

##### Usage
View entries from a backend log file. log_type: app, auth, device, error, or scheduler. Returns most-recent-first, optionally filtered by level and/or search text.

##### Request
**Path parameters:**
- `log_type` (string, required)

**Query parameters:**
- `limit` (integer, default: 100)
- `level` (string, optional)
- `search` (string, optional)

##### Response — `200 OK`
```json
{
  "log_type": "string",
  "entries": [
    {
      "timestamp": "string",
      "level": "string",
      "name": "string",
      "message": "string"
    }
  ]
}
```

##### Errors
401 Not authenticated, 403 Admin access required, 422 Validation error

---

## Devices Communication Layer

*Endpoints for ESP32 device pairing, identity handshake, and real-time control. Not tied to a single frontend screen the way other pages are — "Initialize" and the WebSocket connection are driven by device firmware (no user present), "Link" is called by the app during the pairing UI flow after a user enters the OTP shown by the ESP32.*

### Initialize Device

#### **Endpoint:** `POST /device/initialize`
*Unauthenticated — the device authenticates itself via `secret_key`, not a user Bearer token.*

##### Usage
Called by ESP32 firmware roughly every 60 seconds. Acts as an upsert on `secret_key`:
- If `secret_key` is unrecognized, creates a new `unclaimed` device row.
- If the device is still `unclaimed`, overwrites the stored `invite_code` with whatever was just sent (the OTP is expected to rotate call-to-call while unpaired) and refreshes `last_seen_at`/`is_online`.
- If the device is already `claimed`, `invite_code` is ignored and only `last_seen_at`/`is_online` are refreshed.

Returns `404` when the device has no linked AC yet, so firmware can use the status code alone to decide whether to stay in pairing mode.

Firmware should open the `/device/ws` WebSocket connection (below) right after its first successful call to this endpoint, independent of claim status.

##### Request
```json
{
  "secret_key": "string",
  "invite_code": "string"
}
```
`invite_code` is required when `secret_key` is new, or while the device is still `unclaimed`. It's optional (ignored) once the device is `claimed`.

##### Response — `200 OK`
```json
{
  "device_id": 0,
  "ac_id": 0,
  "status": "claimed"
}
```

##### Errors
400 invite_code is required when registering a new device, 400 invite_code is required while device is unclaimed, 404 Device not linked to any AC, 422 Validation error

---

### Device WebSocket Connection

#### **Endpoint:** `WS /device/ws`
*Unauthenticated at connect time — the device identifies itself via `secret_key` in its first message, not a URL-embedded credential or Bearer token.*

##### Usage
Opened by the ESP32 once, right after its first `POST /device/initialize` call — connection lifecycle is independent of claim status, so it opens pre-claim and stays open through pairing and normal operation. This is how the backend reaches the device in real time for `POST /device/link` confirmations and for delivering AC settings changes (see `PATCH /ACsettings/bulk`). It's additive to the HTTP endpoints on this page, not a replacement for any of them.

##### First message (ESP → backend, required within 5s)
```json
{
  "type": "identify",
  "secret_key": "string"
}
```

##### Command push (backend → ESP)
```json
{
  "type": "command",
  "request_id": "uuid-string",
  "changes": { "is_power_on": true }
}
```

##### Command reply (ESP → backend)
```json
{
  "request_id": "uuid-string",
  "status": "executed",
  "detail": "string, optional"
}
```
`status` is `"executed"` or `"failed"`. Backend applies a 3-second timeout per command; no reply in time counts as `"no_communication"`.

##### Link confirmation push (backend → ESP, no reply expected)
```json
{
  "type": "linked",
  "ac_id": 0,
  "brand_id": 0,
  "brand_name": "string",
  "ir_codes": []
}
```

##### Errors / close codes
`4001` Identify not received within 5s, `4002` First message wasn't a valid identify message, `4003` Unknown `secret_key`

See `firmware.md` for the full connection lifecycle, reconnection guidance, and command-correlation details.

---

### Link Device

#### **Endpoint:** `POST /device/link`
*Requires authentication (Bearer token). Manager or technician only (`ac_device` write permission), scoped to the building the target AC belongs to.*

##### Usage
Completes pairing: called by the app after a user reads the OTP off the ESP32 and enters it. Matches an `unclaimed` device by `invite_code`, links it to `ac_id`, sets device `status` to `claimed`, clears the device's `invite_code`, and sets `is_setup_complete = true` on the AC.

Once the link commits, the backend pushes a `linked` message down the device's WebSocket connection if it's currently connected (see above) — this doesn't change the request/response contract below.

##### Request
```json
{
  "ac_id": 0,
  "invite_code": "string"
}
```

##### Response — `200 OK`
```json
{
  "device_id": 0,
  "ac_id": 0,
  "status": "claimed",
  "ac_setup_complete": true
}
```

##### Errors
400 Invalid or unrecognized pairing code, 400 This AC already has a linked device, 403 Not a member of this building / insufficient permissions, 404 AC not found, 422 Validation error

---

### Submit Sensor Reading

#### **Endpoint:** `POST /device/sensor-reading`
*Unauthenticated — the device authenticates itself via `secret_key`, not a user Bearer token.*

##### Usage
Called by ESP32 firmware (AC Controller only) to log temperature/humidity/power
readings. Also doubles as the post-claim heartbeat — this is the only place
`last_seen_at`/`is_online` are refreshed once a device is `claimed` (`/device/initialize`
is pre-claim only). Requires the device to already be `claimed` and linked to an AC.

##### Request
```json
{
  "secret_key": "string",
  "surrounding_temperature": 26.5,
  "room_humidity": 45.0,
  "power_usage": 1500.0,
  "energy_usage": 0.75,
  "current_consumption": 7.5,
  "voltage": 220.0,
  "hardware_power_on": true
}
```
All fields except `secret_key` are optional — omit any sensor the hardware
revision doesn't have.

##### Response — `200 OK`
```json
{
  "id": 0,
  "device_id": 0,
  "ac_id": 0,
  "timestamp": "2026-08-29T18:23:44.005Z"
}
```

##### Errors
403 Device is not claimed to an AC, 404 Device not found, 422 Validation error
## Reference Data

*Endpoints for static/lookup data used to populate dropdowns and selectors elsewhere in the app.*

### List Brands

#### **Endpoint:** `GET /brands/`
*Requires authentication (Bearer token). Available to both Manager and Member.*

##### Usage
List all AC brands, alphabetically by name. Used to populate the brand dropdown on the Add/Edit AC screen (Floor Management page). Not building-scoped — this is global reference data shared across all buildings.

##### Request
No parameters.

##### Response — `200 OK`
\```json
[
  {
    "id": 1,
    "brand_name": "LG"
  },
  {
    "id": 2,
    "brand_name": "Samsung"
  }
]
\```

##### Errors
401 Not authenticated