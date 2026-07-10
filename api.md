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
    "onboarding_completed": true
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
    "onboarding_completed": true
  }
}
```

##### Errors
401 Invalid email or password
422 Validation error

---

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