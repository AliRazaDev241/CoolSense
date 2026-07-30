# CoolSense Flutter — Handoff Doc

Paste this whole doc into a new chat along with `App.tsx` and `api.md`. It's
self-contained: target folder structure, every file's purpose, exact schemas
for what's NOT built yet, and known open issues.

---

## 1. Target folder structure

```
lib/
  core/                         # app-wide, non-feature infra
    constants/
      app_constants.dart        # API base URL, timeouts, spacing/sizing scale
    theme/
      palettes.dart             # Ultra Lite Arctic + Deep Frost Dark as ThemeData
      theme_controller.dart     # ChangeNotifier, swaps palette, persists choice
    network/
      api_client.dart           # Dio wrapper: JWT auto-attach, error mapping, onUnauthorized hook
  shared/
    ui/                         # was shared/widgets — renamed per new structure
      primitives.dart           # WireInput, PrimaryBtn, OutlineBtn, DropdownInput
      card.dart
      day_chip.dart
      top_bar_actions.dart
      status_toggle_btn.dart
      top_bar.dart              # CoolSenseTopBar: hamburger/back, title, theme toggle, bell
      bottom_nav.dart           # CoolSenseBottomNav: role-filtered tabs
      side_bar.dart             # BuildingSideBar: logout-only drawer (your current name — keep it)
  features/
    auth/
      data/
        auth_service.dart       # POST /auth/register, /auth/login
        jwt_storage.dart        # secure storage: token, user, active building, cached role
      domain/
        user_models.dart        # User, AuthToken, AuthResult, UserRole (plain data classes)
        auth_provider.dart      # ChangeNotifier: session state, login/register/logout/setActiveBuilding
      presentation/
        login_screen.dart
        register_screen.dart
    onboarding/
      data/
        building_api.dart       # POST /building/create, /building/join, GET /building/{id}/my-role
      presentation/
        building_selection_screen.dart
        create_building_screen.dart
    dashboard/
      data/
        floor_api.dart          # GET /floor/{building_id}          — MISSING, spec below
        ac_api.dart              # GET /ac/floor/{floor_id}          — MISSING, spec below
        ac_settings_api.dart     # GET/PATCH /ACsettings(/bulk)      — MISSING, spec below
        group_api.dart           # POST/GET/DELETE /group/*          — MISSING, spec below
        sensor_api.dart          # GET /sensor_readings              — MISSING, spec below
        dashboard_service.dart   # orchestrates the 5 above for the screen — MISSING, spec below
      domain/
        floor.dart, ac.dart, ac_settings.dart, group.dart   # MISSING, specs below
      presentation/
        dashboard_shell.dart     # Scaffold wrapper: top bar + bottom nav + sidebar, tab switch
        dashboard_screen.dart    # the AC remote (built, but needs the data/ files above)
        add_group_screen.dart    # built, same dependency issue
    floor/                       # NOT STARTED — standalone floor management (mockup Screen 4+)
    stats/                       # NOT STARTED
    schedule/                    # NOT STARTED
    members/                     # NOT STARTED
  main.dart
```

**Naming note:** your screenshots show `enum.dart` (not `enums.dart`) and
`side_bar.dart` (not `sidebar.dart`). Either rename your files to match new
code, or tell the new chat your exact current names so imports match — don't
let it guess.

---

## 2. What's already built and working (per your screenshots)

- `core/api/api_client.dart`, `core/api/building_api.dart`
- `core/auth/auth_provider.dart`, `auth_service.dart`, `jwt_storage.dart`
- `core/models/user.dart`, `core/theme/palettes.dart`, `theme_controller.dart`
- `core/constants.dart`, `core/enum.dart`
- `features/auth/presentation/login_screen.dart`, `register_screen.dart`
- `features/onboarding/presentation/building_selection_screen.dart`, `create_building_screen.dart`
- `features/dashboard/presentation/dashboard_shell.dart`, `dashboard_screen.dart` (9+ errors — see below), `add_group_screen.dart` (5 errors)
- `shared/bottom_nav.dart`, `primitives.dart`, `side_bar.dart`, `top_bar.dart`
- `main.dart` (9+ errors — same root cause)

**Root cause of all current errors:** `dashboard_screen.dart` and
`add_group_screen.dart` import `core/models/ac_settings.dart`, `core/models/group.dart`,
`core/api/floor_api.dart`, `ac_api.dart`, `group_api.dart`, `sensor_api.dart`,
and `features/dashboard/data/dashboard_service.dart` — **none of these exist
in your project.** Everything else should be fine once these are created.

---

## 3. Exact specs for the missing files

### `core/models/floor.dart`
```json
// GET /floor/{building_id} → array of:
{ "id": 0, "floor_name": "string", "building_id": 0 }
```

### `core/models/ac.dart`
```json
// GET /ac/floor/{floor_id} → array of:
{ "id": 0, "device_name": "string", "brand": "string", "model": "string", "floor_id": 0 }
```

### `core/models/ac_settings.dart`
```json
// GET /ACsettings?ac_ids=[...] (query param array, NOT a request body —
// api.md's "Request" block for this endpoint is a doc artifact, ignore it)
// Response — each field is an aggregate across the requested ac_ids:
{
  "temperature": { "value": 24.0, "is_mixed": false },
  "temperature_anchor": 24.0,
  "is_power_on": { "value": true, "is_mixed": false },
  "mode": { "value": "cool", "is_mixed": false },
  "fan_speed": { "value": "auto", "is_mixed": false },
  "swing_enabled": { "value": false, "is_mixed": false },
  "eco_mode": { "value": false, "is_mixed": false }
}
```
Needs a small generic `Aggregate<T>` wrapper class (or one per field) with
`value` + `isMixed`, plus `temperatureAnchor` as a plain double (used when
`temperature.is_mixed == true` and you still need a display anchor).

Also holds `SensorReadingAggregate` (see sensor_api.dart below) if you keep
them in the same models file as before — your call.

```
// PATCH /ACsettings/bulk — request body, all fields optional except ac_ids:
{
  "ac_ids": [1, 2, 3],
  "is_power_on": true,
  "temperature": 24.0,
  "fan_speed": "auto",
  "mode": "cool",
  "swing_enabled": false,
  "eco_mode": false
}
```
Constraints: temperature 16.0–32.0, step 0.5 (`AcConstants` in `app_constants.dart`).

### `core/models/group.dart`
```json
// GET /group/{building_id} → array of:
{ "id": 0, "group_name": "string", "ac_ids": [1, 2, 3] }
```
```json
// POST /group/create — request:
{ "group_name": "string", "building_id": 0, "ac_ids": [1, 2, 3] }
```
`DELETE /group/{group_id}` — no body, just the path param.

### `core/api/*.dart` files
Each is a thin wrapper: constructor takes `ApiClient`, one method per endpoint
above, returns the parsed model. `floor_api.dart`/`ac_api.dart`/`group_api.dart`
list-endpoints return a bare JSON array — `ApiClient._request` wraps bare
arrays as `{'data': [...]}`, so unwrap via `json['data'] as List`.

### `features/dashboard/data/dashboard_service.dart`
Orchestrates the above for the screen. Needs:
- `FloorWithAcs` (pairs a `Floor` with its `List<Ac>`) — used by both
  `dashboard_screen.dart` and `add_group_screen.dart`.
- `loadFloorsWithAcs(buildingId)` → fetch floors, then fetch ACs per floor
  (parallel via `Future.wait`), zip into `List<FloorWithAcs>`.
- `loadGroups(buildingId)`, `createGroup(...)`, `deleteGroup(groupId)`.
- `fetchSettings(acIds)`, `fetchSensors(acIds)`, `applyUpdate(...)` (calls bulk PATCH).
- `resolveSelectedAcIds({selectedAcIds, selectedGroupIds, groups})` — merges
  individually-checked AC ids with all ACs belonging to checked groups, dedup.

---

## 4. RBAC / JWT status

**Working:**
- JWT stored via `flutter_secure_storage`, auto-attached per request by `api_client.dart`.
- `AuthProvider.isManager` derived from `GET /building/{id}/my-role` (tier: `manager`/`member`).
- `CoolSenseBottomNav` hides the Stats tab for non-managers — this is a real,
  testable RBAC boundary right now.
- A user can only belong to **one** building — no building-picker needed,
  `AuthProvider.setActiveBuilding` is called once right after onboarding.

**Backend addition made mid-session (confirm it's merged):**
`GET /building/{building_id}/my-role` → `{"tier": "manager", "role_name": "homeowner"}`.
Needs `core/rbac.py: require_membership()`, `services/roles.get_role_by_id`,
`schema.MyRoleResponse`, and the route in `routers/building.py`. If this
endpoint isn't live yet, onboarding will break at `setActiveBuilding`.

**Not yet enforced client-side (still open):**
- Floor/Schedule/Members screens don't exist yet — until they do, the
  Manager-vs-Member "can view but not add/edit/remove" split can't be tested.
  Backend's `ac_settings` permission is granted to BOTH tiers equally, so the
  Dashboard screen itself doesn't exercise a role restriction — only Stats
  tab visibility does, currently.
- **Backend gap found but unresolved:** `core/rbac.py`'s `PERMISSIONS` dict
  has `"floor": {"read": {...}}` with **no `"write"` key at all** — meaning
  as written, nobody (not even Manager) can currently pass a
  `require_permission("floor", "write", ...)` check, because no tier is in
  that set. If floor create/delete is supposed to be Manager-only, this dict
  needs a `"write": {Tier.MANAGER}` entry added.
- **Also unresolved:** `api.md` (as of last check) only documents
  `GET /floor/{building_id}` — no create/delete endpoints for floors were
  found. If the Floor screen needs add/delete, those backend endpoints may
  not exist yet. Confirm before building the Floor feature.

---

## 5. Other things fixed/learned this session (so they don't get re-broken)

- Login is by **`email`**, not username (`POST /auth/login: {"email", "password"}`).
- Register requires `confirm_password` sent to the backend, not just checked client-side.
- `AuthService`/`AuthProvider`/`BuildingApi` wiring in `main.dart` uses plain
  `Provider<T>` for non-ChangeNotifier singletons (`ApiClient`, `JwtStorage`,
  `AuthService`, `BuildingApi`, and the 5 dashboard API classes +
  `DashboardService`), and `ChangeNotifierProvider` only for `AuthProvider`/`ThemeController`.
- Temperature step is `0.5°`, not whole degrees (mockup simplified this).
- Always check `api.md`'s exact field names before writing endpoint code —
  don't infer from model names (this bit us twice: login field, and the
  GET /ACsettings query-vs-body doc artifact).

---

## 6. Suggested next steps in the new chat

1. Create the 9 missing files in section 3 (models + api wrappers + dashboard_service).
2. Confirm `GET /building/{building_id}/my-role` is merged on the backend.
3. Resolve the floor `write` permission gap and floor create/delete endpoint
   question with the backend before starting the Floor feature screens.
4. Then: Floor management screens, Stats, Schedules, Members — same
   data/domain/presentation pattern each time.
