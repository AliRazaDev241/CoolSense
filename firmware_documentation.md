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
Called by ESP32 firmware roughly every 60 seconds **while unclaimed**. Acts as an upsert on `secret_key`:
- If `secret_key` is unrecognized, creates a new `unclaimed` device row.
- If the device is still `unclaimed`, overwrites the stored `invite_code` (the OTP shown on the LCD) with whatever was just sent — this is expected to rotate call-to-call while unpaired — and refreshes `last_seen_at`/`is_online`.
- If the device is already `claimed`, `invite_code` is ignored and only `last_seen_at`/`is_online` are refreshed.

Returns `404` when the device has no linked AC yet, so firmware can use the status code alone to decide whether to stay in pairing mode (i.e. keep the OTP on the LCD).

**Firmware polling contract:** call this endpoint repeatedly (~60s) until a `200` is returned instead of `404` — that's the signal a link has completed. Once `200` is received, stop calling `/device/initialize` entirely; `/device/sensor-reading` becomes the ongoing heartbeat from that point on (see below).

**Once linked, the response also returns the AC's brand and all of that brand's IR codes**, so the ESP32 can cache them locally and build/execute commands (power, temp, mode, etc.) itself without round-tripping to the backend per command. This applies both the moment a link completes and on any subsequent call before firmware has stopped polling (e.g. a reboot that re-checks-in before the "stop polling" logic kicks in) — a device that's already `claimed` gets its brand/codes back every time, not just on the first `200`.

**WebSocket note:** firmware should open the `/device/ws` connection (see below) immediately after its **first** successful call to this endpoint, regardless of whether that call returns `200` or `404`. The WS connection's lifecycle is independent of claim status — it opens once, pre-claim, and stays open through pairing and normal operation.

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
  "status": "claimed",
  "brand_id": 1,
  "brand_name": "Haier",
  "ir_codes": [
    {
      "command_name": "power_on",
      "raw_data": { "..." : "..." },
      "protocol": "NEC",
      "frequency": 38,
      "is_verified": true
    },
    {
      "command_name": "power_off",
      "raw_data": { "..." : "..." },
      "protocol": "NEC",
      "frequency": 38,
      "is_verified": true
    }
  ]
}
```

> **Note:** `status` is one of `"unclaimed"` | `"claimed"` (see `chk_device_status` constraint in `models.py`). A device still pairing will get a `404` (see Errors) rather than a `200` with `status: "unclaimed"`, since `ac_id` doesn't exist yet in that case.
>
> `brand_id`, `brand_name`, and `ir_codes` are only populated once the device is linked to an AC (i.e. always alongside `status: "claimed"` — a `404` response never includes them, since there's no AC yet to resolve a brand from). `ir_codes` is a **flat, unfiltered list** — every command registered for that brand via `POST /brand/register`, including any with `is_verified: false`. Firmware is expected to key off `command_name` itself (e.g. `"power_on"`, `"temp_up"`, `"mode_cool"`) to figure out which code to fire for a given app-side action; there's no server-side grouping by capability. **Open question, not yet decided:** whether unverified codes should be filtered out server-side before reaching production hardware — currently they are not, so a brand with codes still mid-capture will hand all of them to any AC Controller using that brand.

##### Errors
`400` invite_code is required when registering a new device, `400` invite_code is required while device is unclaimed, `404` Device not linked to any AC, `422` Validation error

---

#### WebSocket Connection (Device Channel)

##### **Endpoint:** `WS /device/ws`
*Unauthenticated at the transport level — the device identifies itself via `secret_key` in the first message after connecting, not a user Bearer token or a URL-embedded credential (deliberately avoided so the secret never lands in proxy/access logs).*

##### Usage
The AC Controller opens this connection **once, right after its first successful `POST /device/initialize` call** — i.e. at boot/first check-in, before the device is claimed — and holds it open continuously through pairing and past claiming. It's the transport `POST /device/link` and `PATCH /ACsettings/bulk` use to reach the device in real time. It is **additive**: `/device/initialize` polling continues unchanged, and `/device/sensor-reading` / `/device/report-state` stay HTTP.

##### Identify handshake (first message, ESP → backend)
```json
{
  "type": "identify",
  "secret_key": "string"
}
```
Must be sent within **5 seconds** of the connection opening, or the backend closes it. `secret_key` must match an existing `Device` row — `/device/initialize` must have been called at least once already; the WebSocket does not create a device.

##### Command dispatch (backend → ESP)
```json
{
  "type": "command",
  "request_id": "uuid-string",
  "changes": { "is_power_on": true }
}
```
Sent when `PATCH /ACsettings/bulk` needs to deliver a change to this device. Only the changed field(s) are sent — same contract as before. `request_id` is generated per-command and must be echoed back in the reply so the backend can match it to the right in-flight request; multiple commands can be in flight for the same device concurrently.

##### Command reply (ESP → backend)
```json
{
  "request_id": "uuid-string",
  "status": "executed",
  "detail": "optional string, e.g. why it failed"
}
```
`status` is `"executed"` or `"failed"`. A reply with no matching `request_id` (already timed out, or unsolicited) is logged and ignored rather than erroring the connection. The backend applies a **3-second timeout** per command — no reply in time is treated as `"no_communication"`, same threshold as the old HTTP stopgap.

##### Link confirmation push (backend → ESP, fire-and-forget)
```json
{
  "type": "linked",
  "ac_id": 0,
  "brand_id": 1,
  "brand_name": "Haier",
  "ir_codes": [
    { "command_name": "power_on", "raw_data": { "...": "..." }, "protocol": "NEC", "frequency": 38, "is_verified": true }
  ]
}
```
Sent immediately after `POST /device/link` commits, over this same connection, so the ESP gets its brand/IR codes right away instead of waiting for its next `/device/initialize` poll. No reply expected. If the ESP happens to be disconnected at that exact moment, `/device/link` still succeeds — the DB link is the source of truth — and the ESP picks up the link on its next `/device/initialize` call or WS reconnect instead.

##### Reconnection
Firmware is expected to reconnect with **exponential backoff and jitter** if the connection drops: start around 1s, double on each failed attempt, cap at 30–60s, jitter ±20%. This matters most on backend restarts — every connected device drops at once, and jitter keeps them from all reconnecting in the same instant and hammering the backend.

##### Heartbeats
Any inbound frame without a `request_id` (e.g. a firmware-side ping) is treated as connection activity only — nothing to correlate, no reply required.

##### Close codes
`4001` Identify not received within 5s, `4002` First message wasn't a valid identify message, `4003` Unknown `secret_key`

---

#### Link Device

##### **Endpoint:** `POST /device/link`
*Requires authentication (Bearer token). Manager or technician only (`ac_device` write permission), scoped to the building the target AC belongs to. Called by the app, not firmware.*

##### Usage
Completes pairing: called by the app after a user reads the OTP off the ESP32's LCD and enters it. Matches an `unclaimed` device by `invite_code`, links it to `ac_id`, sets device `status` to `claimed`, clears the device's `invite_code`, and sets `is_setup_complete = true` on the AC.

**WebSocket note:** once the link commits, the backend pushes a `linked` message (brand + IR codes) down the device's already-open WebSocket connection if it's currently connected — see WebSocket Connection above. This is a side effect only; it doesn't change this endpoint's request/response contract.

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

##### **Endpoint:** `POST /device/report-state`
*Unauthenticated — the device authenticates itself via `secret_key`, not a user Bearer token.*

##### Usage
Called by the AC Controller when its IR receiver detects a command fired by the AC's own physical remote (not the ESP32's transmitter). Command decoding — matching the raw IR signal against the brand's cached `ir_codes` (from `/device/initialize`) to figure out what changed — happens entirely on the ESP32. The backend never receives raw IR data or `command_name`; it only receives the resulting setting value(s), and merges them into that AC's `ACSettings` row so state stays accurate even when the change didn't originate from the app or a schedule.

All setting fields are optional and merge-only: only fields actually present in the request are applied, everything else keeps its current DB value. Today's firmware always reports the full current state (all six fields) on every detected command, but the endpoint doesn't depend on that — a future firmware revision that reports only the single changed field works the same way with no schema change needed.

If no `ACSettings` row exists yet for the linked AC, one is created first using the same defaults as the app-driven bulk-update endpoint, then the reported field(s) are applied on top.

Also doubles as a heartbeat — `last_seen_at`/`is_online` are refreshed on every call, same as `/device/sensor-reading`.

##### Request
```json
{
  "secret_key": "string",
  "is_power_on": true,
  "temperature": 24.0,
  "fan_speed": "auto",
  "mode": "cool",
  "swing_enabled": false,
  "eco_mode": false
}
```
All fields except `secret_key` are optional. A field that's omitted is left untouched in the DB rather than reset to a default — only fields present in the request are written.

##### Response — `200 OK`
```json
{
  "ac_id": 0,
  "updated": true
}
```
Returns only a confirmation, not the full settings row — firmware already knows the state it just sent, so echoing it back adds nothing.

##### Errors
`403` Device is not claimed to an AC, `404` Device not found, `422` Validation error

> **Note:** A request with `secret_key` only and no setting fields is currently accepted as a silent no-op (`updated: true`, nothing changed) rather than rejected — not yet decided whether that should instead be a `422`.
>
> `command_name` is not part of this request — decoding is entirely ESP-side, so the backend has no use for the raw command label, only the resolved setting(s) it maps to.

---

#### Send Command to AC (backend → ESP32 direction)

##### **Mechanism:** WebSocket push over the device's existing connection
*Implemented. Replaces the earlier backend-initiated-HTTP stopgap — `Device` still has no IP/hostname field, and doesn't need one now: the ESP32 dials out and holds the connection open (see WebSocket Connection above), so the backend never needs to reach the device's network location directly.*

##### Usage
Triggered by `PATCH /ACsettings/bulk` (app-driven settings changes) and, eventually, schedule execution (not yet implemented). For **each AC in the request independently** — since every AC has its own physical ESP32 — the backend:

1. Applies the requested change(s) to that AC's `ACSettings` row **in memory** (not yet committed).
2. Looks up the AC's device in the connection registry. If it has no live WebSocket connection, this AC is immediately treated as `no_communication` — no dispatch attempted.
3. If connected, sends a `command` message with a fresh `request_id` (see WebSocket Connection above) and waits up to **3 seconds** for a matching reply.
4. Based on the outcome:
   - **Executed (ESP32 replies `status: "executed"`):** commits the `ACSettings` change.
   - **Failed (ESP32 replies `status: "failed"`) or no communication (no live connection, or no reply within 3s):** rolls back — that AC's settings row is left exactly as it was before the request.

This is **per-AC, not all-or-nothing for the batch**: some ACs can succeed and commit while others fail and roll back, independently, in the same call.

##### Effect on `PATCH /ACsettings/bulk` (app-facing)
Response shape is unchanged from the earlier stub-era contract — still exposes per-AC outcomes:
```json
{
  "updated": [
    { "id": 1, "ac_id": 1, "is_power_on": true, "...": "..." }
  ],
  "results": [
    { "ac_id": 1, "committed": true, "delivery_status": "executed", "detail": null },
    { "ac_id": 2, "committed": false, "delivery_status": "no_communication", "detail": "Device has no active WebSocket connection" }
  ]
}
```
`updated` only contains rows that actually committed. An AC with no linked device, or a linked device with no live connection, is treated the same as `no_communication`.

##### Open items
- **Message contracts are proposed, not yet validated against real firmware.** `identify`/`command`/reply/`linked` shapes above are what the backend implements against — confirm before ESP-side work locks them in.
- **Multi-instance backends:** the connection registry is in-process memory only (no Redis). If the backend ever runs more than one instance, a device connected to instance A is unreachable from instance B — deferred until horizontal scaling is actually needed, same stance as the planned app-side `BuildingSocket` work.
- **Unverified IR codes:** still unfiltered in the `linked` push and in `/device/initialize`'s response — same open question as before, not yet decided.