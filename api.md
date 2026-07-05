## Register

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