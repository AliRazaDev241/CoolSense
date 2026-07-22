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