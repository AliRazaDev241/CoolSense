# Firmware Documentation

## Overview

The system is made up of 2 devices on the firmware side:

### 1. The Initializer
- Used by developers to configure IR codes for each individual AC brand and store them for reuse.
- This device is used to add brand support to the app.
- It uses an IR receiver to which different signals are sent from a remote; the ESP32 then decodes and sends IR codes for each command to the backend to store in the DB, so that custom commands can later be sent to the AC Controller as needed to control the AC.

### 2. The AC Controller
- The final product that customers buy.
- Consists of a receiver and emitter (IR LEDs), a CT sensor, a temperature/humidity sensor, and an LCD screen.
- The LCD screen displays an OTP which the user enters in the app to pair the ESP32 to an individual AC.
- The transmitter sends commands received from the backend to the AC to control its current state.
- The receiver detects IR codes from the AC's physical remote and reports them to the backend, so the AC's current state stays accurate even when commands come from the remote instead of the ESP32's transmitter.
- The CT sensor, humidity sensor, and temperature sensor monitor the AC's current state and report it to the backend for logging and analysis.

---

## API Documentation

### Device 1: Initializer

#### Register Brand & IR Codes

##### **Endpoint:** `POST /brand/register`
*Unauthenticated — implemented the same way as the AC Controller's device-side endpoints (no user Bearer token). Called directly by developer tooling/the Initializer, not by an end user.*

##### Usage
Registers an AC brand along with one or more IR codes for it in a single call. Acts as an **upsert**:
- If `brand_name` doesn't exist yet, creates a new `Brand` row.
- If `brand_name` already exists, reuses the existing brand — this lets the Initializer be re-run against the same brand to add more commands later.
- For each entry in `ir_codes`: if a row already exists for that `(brand_id, command_name)` pair (see `uq_brand_command` in `models.py`), its `raw_data`, `protocol`, `frequency`, and `is_verified` are **overwritten** with the new values rather than rejected. If it's a new `command_name` for that brand, a new `IRCode` row is created.

##### Request
```json
{
  "brand_name": "Haier",
  "ir_codes": [
    {
      "command_name": "power_on",
      "raw_data": { "..." : "..." },
      "protocol": "NEC",
      "frequency": 38,
      "is_verified": false
    },
    {
      "command_name": "power_off",
      "raw_data": { "..." : "..." },
      "protocol": "NEC",
      "frequency": 38,
      "is_verified": false
    }
  ]
}
```
`raw_data` shape is not fixed — it's stored as JSONB and depends on the protocol/capture format the Initializer uses (e.g. NEC hex code vs. a raw timing array). `protocol` and `is_verified` are optional; `frequency` defaults to `38` (kHz) if omitted.

##### Response — `200 OK`
```json
{
  "brand_id": 1,
  "brand_name": "Haier",
  "codes_registered": 2,
  "ir_codes": [
    {
      "id": 5,
      "command_name": "power_on",
      "protocol": "NEC",
      "frequency": 38,
      "is_verified": false
    },
    {
      "id": 6,
      "command_name": "power_off",
      "protocol": "NEC",
      "frequency": 38,
      "is_verified": false
    }
  ]
}
```
`codes_registered` counts all codes in the request that were created **or** updated (i.e. `len(ir_codes)` in the response), not just newly-created ones.

##### Errors
`422` Validation error (missing/malformed fields, empty `ir_codes` list), `500` DB failure creating the brand or committing IR codes

---

### Device 2: AC Controller

*Endpoints below are implemented and live in `routers/device.py` / `services/device.py`. These are called by ESP32 firmware directly — no user is present, so none of them use Bearer-token auth for the device side. "Link" is the one exception: it's called by the app (with a user's Bearer token) during the in-app pairing flow, not by the firmware itself.*

#### Initialize Device

##### **Endpoint:** `POST /device/initialize`
*Unauthenticated — the device authenticates itself via `secret_key`, not a user Bearer token.*

##### Usage
Called by ESP32 firmware roughly every 60 seconds. Acts as an upsert on `secret_key`:
- If `secret_key` is unrecognized, creates a new `unclaimed` device row.
- If the device is still `unclaimed`, overwrites the stored `invite_code` (the OTP shown on the LCD) with whatever was just sent — this is expected to rotate call-to-call while unpaired — and refreshes `last_seen_at`/`is_online`.
- If the device is already `claimed`, `invite_code` is ignored and only `last_seen_at`/`is_online` are refreshed.

Returns `404` when the device has no linked AC yet, so firmware can use the status code alone to decide whether to stay in pairing mode (i.e. keep the OTP on the LCD).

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

> **Note:** `status` is one of `"unclaimed"` | `"claimed"` (see `chk_device_status` constraint in `models.py`). A device still pairing will get a `404` (see Errors) rather than a `200` with `status: "unclaimed"`, since `ac_id` doesn't exist yet in that case.

##### Errors
`400` invite_code is required when registering a new device, `400` invite_code is required while device is unclaimed, `404` Device not linked to any AC, `422` Validation error

---

#### Link Device

##### **Endpoint:** `POST /device/link`
*Requires authentication (Bearer token). Manager or technician only (`ac_device` write permission), scoped to the building the target AC belongs to. Called by the app, not firmware.*

##### Usage
Completes pairing: called by the app after a user reads the OTP off the ESP32's LCD and enters it. Matches an `unclaimed` device by `invite_code`, links it to `ac_id`, sets device `status` to `claimed`, clears the device's `invite_code`, and sets `is_setup_complete = true` on the AC.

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
`400` Invalid or unrecognized pairing code, `400` This AC already has a linked device, `403` Not a member of this building / insufficient permissions, `404` AC not found, `422` Validation error

> **TODO** — no unlink/replace-device endpoint exists yet. Needed eventually for broken hardware or a customer swapping units, since `link` currently errors out if the AC already has a claimed device.

---

#### Submit Sensor Reading

##### **Endpoint:** `POST /device/sensor-reading`
*Unauthenticated — the device authenticates itself via `secret_key`, not a user Bearer token.*

##### Usage
Called by ESP32 firmware (AC Controller only) to log temperature/humidity/power readings. Also doubles as the post-claim heartbeat — this is the only place `last_seen_at`/`is_online` are refreshed once a device is `claimed` (`/device/initialize` is pre-claim only). Requires the device to already be `claimed` and linked to an AC.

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
All fields except `secret_key` are optional — omit any sensor the hardware revision doesn't have.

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
`403` Device is not claimed to an AC, `404` Device not found, `422` Validation error

---

#### Report Detected Command (remote-triggered state changes)

> **TODO** — not yet implemented. Per the Overview, the AC Controller's IR receiver needs to detect commands sent by the AC's own physical remote (not the ESP32's transmitter) and report the resulting state change to the backend, so `ACSettings` stays accurate even when the app/schedule didn't originate the change. No endpoint exists for this yet — likely a `POST /device/report-state` or similar, decoding the raw IR signal against the brand's stored `ir_codes` (now registerable via `POST /brand/register`, see above) to figure out what changed.

#### Send Command to AC (backend → ESP32 direction)

> **TODO** — not yet implemented / not yet documented. The Overview describes the transmitter sending commands received from the backend to control the AC, but there's no documented mechanism yet for how the ESP32 *receives* a pending command from the backend (e.g. polling an endpoint, or a push mechanism). Related to the "on the horizon" WebSocket work — worth deciding whether AC Controllers get pushed commands over the same `BuildingSocket`/`ConnectionManager` layer being built for the app, or need their own channel.

#### ESP32 Authentication for `report-state`/future write endpoints

> **TODO** — flagged on the roadmap already (per-device API key provisioning pattern planned). Currently `secret_key` alone gates `/device/initialize` and `/device/sensor-reading`, and `/brand/register` has no device-identity check at all beyond validation; decide whether this is sufficient long-term or whether a rotating/provisioned key is needed once OTA and remote-command endpoints exist, since a leaked `secret_key` (or open access to `/brand/register`) would currently let an attacker impersonate a claimed device indefinitely or pollute the brand/IR-code catalog.