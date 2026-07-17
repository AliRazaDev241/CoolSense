# CoolSense Backend — Handoff Doc

Paste this into a new chat along with `api.md`, `core/auth.py`, `core/rbac.py`,
`core/logger.py`, `core/resource_resolver.py`, and `models.py`/`schema.py` if
touching anything involving those.

---

## 1. Folder structure (current, from your screenshots)

```
backend/
  core/
    auth.py               # password hashing, JWT create/verify, get_current_user dependency
    db.py                 # get_db session dependency
    logger.py              # get_logger(name) factory
    rbac.py                 # Tier enum, ROLE_TIER map, PERMISSIONS dict, require_permission, require_membership
    resource_resolver.py    # resolve_building_id_from_* functions (one per param-source pattern)
  logs/
    app.log, auth.log, device.log, error.log, scheduler.log
  routers/                 # HTTP layer — orchestration + logging ONLY, no DB logic
    ac_settings.py, ac.py, auth.py, building.py, floor.py,
    group.py, invite.py, member.py, sensor_readings.py, stats.py
  services/                 # DB logic + rollback/raise ONLY, no logging
    ac_settings.py, ac.py, auth.py, building.py, floor.py,
    group.py, invite.py, member.py, roles.py
  .env
  init_db.py
  main.py                   # FastAPI app, CORS, router includes
  models.py                  # SQLAlchemy models
  populate_db.py, seed.py    # seed data scripts
  requirements.txt
  schema.py                  # Pydantic request/response models
```

---

## 2. Established patterns (don't deviate without a reason)

- **Layering:** `routers/` = HTTP + logging only. `services/` = DB queries +
  commit/rollback + raising `HTTPException`. `core/` = auth/RBAC/DB/logging
  infra, imported by both layers.
- **Logging belongs only in routers.** Services never log — they raise, and
  the router logs the outcome (success or the caught exception's detail).
- **RBAC via `require_permission(resource, action, building_id_resolver)`** —
  a dependency factory. It resolves `building_id` via the passed resolver
  (which pulls whatever path/body param that endpoint actually has), looks up
  the caller's `Member` row for that building, maps their `Role.role_name` →
  `Tier` via `ROLE_TIER`, then checks `PERMISSIONS[resource][action]`.
- **`require_membership(building_id_resolver)`** — same shape but no
  permission check, just confirms active membership. Used where discovering
  your own role IS the request (e.g. `GET /building/{id}/my-role`) so it
  can't gate on a permission it doesn't have yet.
- **Resolvers are one-per-parameter-shape**, not one-per-endpoint — e.g.
  `resolve_building_id_from_path` works for any endpoint with `building_id`
  as a path param. Only add a new resolver if the param source genuinely
  differs (e.g. resolving building_id by looking up an `ac_id` first).
- **RBAC only applies once a user has a `Member` row.** Building create/join
  endpoints are auth-only (`get_current_user`), since role assignment is
  their *output*, not a precondition.
- **Role names** are stored lowercase, no separators: `admin`, `technician`,
  `officemanager`, `homeowner`, `employee`, `familymember`. `ROLE_TIER` maps
  these down to 4 tiers: `Tier.ADMIN`, `Tier.TECHNICIAN`, `Tier.MANAGER`
  (officemanager + homeowner), `Tier.MEMBER` (employee + familymember).
- **Same-table origin isn't a reason to split endpoints** — same semantic
  resource + same RBAC tier decides router grouping, not which table it reads.
- **`api.md` lives at the project root** (not inside `backend/`) — it's the
  contract for both the Flutter and ESP32 teams, keep it in sync with any
  schema/route change.

---

## 3. RBAC PERMISSIONS dict — current state (from rbac.py)

```python
PERMISSIONS = {
    "firmware": {"read": {ADMIN}, "write": {ADMIN}},
    "device_registry": {"read": {ADMIN, TECHNICIAN}, "write": {ADMIN, TECHNICIAN}},
    "system_health": {"read": {ADMIN}},
    "building": {"read": {TECHNICIAN, MANAGER, MEMBER}, "write": {MANAGER}},
    "ac_device": {"read": {TECHNICIAN, MANAGER, MEMBER}, "write": {TECHNICIAN, MANAGER}},
    "ac_settings": {"read": {MANAGER, MEMBER}, "write": {MANAGER, MEMBER}},
    "members": {"read": {MANAGER, MEMBER}, "write": {MANAGER}},
    "schedules": {"read": {MANAGER, MEMBER}, "write": {MANAGER}},
    "reports": {"read": {MANAGER}},
    "floor": {"read": {TECHNICIAN, MANAGER, MEMBER}},   # <-- NO "write" KEY AT ALL, see open issue #1
    "groups": {"read": {MANAGER, MEMBER}, "write": {MANAGER}},
    "sensor_readings": {"read": {MANAGER, MEMBER}},
    "invite": {"write": {MANAGER}},
}
```

---

## 4. Open issues (unresolved when this session ended)

**#1 — `floor` resource has no `"write"` permission tier.**
As written, `require_permission("floor", "write", ...)` would 403 for
*everyone*, including Admin/Manager, since no tier is in that set. If floor
create/delete/rename is meant to be Manager-only, add:
```python
"floor": {
    "read": {Tier.TECHNICIAN, Tier.MANAGER, Tier.MEMBER},
    "write": {Tier.MANAGER},
},
```

**#2 — No floor create/delete endpoints found in `api.md`** (as of last
check, only `GET /floor/{building_id}` and `GET /ac/floor/{floor_id}` exist
under Dashboard). If the Flutter Floor management screen needs add/rename/
delete, these routes+services+schema entries don't exist yet and need to be
built (mirror the `building.py` create/join pattern, gated by the fixed
`floor`/`write` permission above).

**#3 — Confirm `GET /building/{building_id}/my-role` is merged**, added
mid-session for the frontend to discover its own tier (JWT has no role
claim — it's per-building via `Member`→`Role`, not a `User` column). Needs:
- `core/rbac.py`: `require_membership(building_id_resolver)` — same shape as
  `require_permission` but no permission check, just active-membership.
- `services/roles.py`: reuses existing `get_role_by_id`.
- `schema.py`: `MyRoleResponse(tier: str, role_name: str)`.
- `routers/building.py`: `GET /{building_id}/my-role` using `require_membership`
  + `resolve_building_id_from_path`, looks up role via `get_role_by_id`, maps
  to tier via `ROLE_TIER`, returns `MyRoleResponse`.

**#4 — `GET /ACsettings`'s doc in `api.md` shows a `"Request"` JSON body**,
but the Parameters section says `ac_ids` is a **query** array param. Treat
the query-param behavior as correct (already fixed backend-side per earlier
debugging this session — the resolver was wrongly wired to expect a body on
a GET). The doc's "Request" block is a leftover artifact, not literal.

---

## 5. Frontend-facing contract reminders (don't break these)

- `POST /auth/login` takes `{"email": ..., "password": ...}` — NOT username.
- `POST /auth/register` requires `confirm_password` in the body, validated
  server-side, not just client-side.
- `PATCH /ACsettings/bulk` accepts partial updates — only send fields being
  changed. Temperature constraint: 16.0–32.0, step 0.5.
- A user belongs to exactly **one** building — no multi-building support is
  being built on the frontend, so don't design new endpoints assuming a user
  might need to pick between buildings.
