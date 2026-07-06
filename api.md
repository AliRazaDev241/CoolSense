##  

**Page:** Register

**Endpoint:** `POST /auth/register`

### Request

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

### Response — `200 OK`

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

### Errors
| Status | Meaning |
|--------|---------|
| 400 | Email already registered |
| 400 | Username already taken |
| 422 | Validation error |

**422 examples:**

Weak password:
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

Password mismatch:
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

Invalid email format:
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


## Login


**Page:** Login

**Endpoint:** `POST /auth/login`

### Request

```json
{
  "email": "user@example.com",
  "password": "string"
}
```

### Response — `200 OK`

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

### Errors

| Status | Meaning |
|--------|---------|
| 401 | Invalid email or password |
| 422 | Validation error |


## Create Building

**Page:** Building Setup

**Endpoint:** `POST /building/create`

*Requires authentication (Bearer token).*

### Request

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

### Response — `200 OK`

```json
{
  "id": 1,
  "type": "home",
  "name": "Home Sweet Home"
}
```

### Errors

| Status | Meaning |
|--------|---------|
| 401 | Not authenticated / invalid or expired token |
| 422 | Validation error |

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

## Join Building

**Page:** Building Setup

**Endpoint:** `POST /building/join`

*Requires authentication (Bearer token).*

### Request

```json
{
  "invite_code": "headache1"
}
```

**Constraints:**
- `invite_code`: 1–20 chars

### Response — `200 OK`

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

### Errors

| Status | Meaning |
|--------|---------|
| 400 | Invalid, expired, or fully used invite code |
| 401 | Not authenticated / invalid or expired token |
| 422 | Validation error |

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