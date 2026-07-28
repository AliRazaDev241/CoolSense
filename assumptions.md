w# Codebase Assumptions & TODO Audit

## backend/populate_db.py
### Line 281 — NEEDS HUMAN DECISION
> `# Increment cumulative energy (convert W to kW, assume 1 hour)`
Analysis: The seed script uses a 1-hour interval assumption to generate fake cumulative energy data. This is a conscious design choice for dummy data generation rather than a production flaw.

## frontend/coolsense_app/lib/shared/ui/side_bar.dart
### Line 21 — LIKELY FIXED (safe to delete)
> `// NOTE: assumes auth.user has username/email, and that auth.roleName (or equivalent) surfaces auth/me's role_name directly...`
Analysis: Tracing to `AuthProvider` confirms it explicitly exposes `tier` and `role`. The caller code now correctly computes `roleName` using `auth.role?.roleName ?? auth.tier`, meaning the provider's fields are mapped correctly and this comment is stale scaffolding.

### Line 99 — UNRESOLVED
> `// what it does: issues a temporary, scoped credential that`
Analysis: Describes the intent of the "Technician Access Code" tile, which is currently a placeholder marked "Coming soon".
Suggested fix: Implement the technician access code generation endpoint in the backend and wire it to this tile in the UI, replacing the static placeholder.

## frontend/coolsense_app/lib/features/stats/domain/stats_models.dart
### Line 6 — NEEDS HUMAN DECISION
> `/// NOTE: /stats/comparison's bucket meaning depends on filter:`
Analysis: Documentation explaining the API response payload structure to frontend developers.

### Line 49 — UNRESOLVED
> `/// Assumption: the API returns filters in ascending order (1D, 7D, 30D),`
Analysis: The code relies on the backend returning filters pre-sorted to safely pick `filters.last` as the default filter.
Suggested fix: Update the `AvailableFilters.fromJson` factory to explicitly sort the incoming string filters by duration before assigning them, ensuring safety regardless of the backend's arbitrary list ordering.

### Line 106 — UNRESOLVED
> `/// TODO(backend): by-floor does not return per-floor AC counts`
Analysis: The mockup requires an active vs total AC count per floor (e.g., "9/12"), which the backend `GET /stats/by-floor` doesn't currently provide. (Also referenced in `stats_screen.dart` lines 10, 804).
Suggested fix: Update the `GET /stats/by-floor` endpoint in `backend/routers/stats.py` and its backend service to aggregate and return `active_ac_count` and `total_ac_count`. Then map these fields in `FloorStat.fromEntry` and render them in the UI.

## frontend/coolsense_app/lib/features/dashboard/presentation/add_group_screen.dart
### Line 67 — UNRESOLVED
> `// (the Dashboard's own selection) — see note below, this needs a`
Analysis: `createGroup` uses the dashboard's active filter state (`effectiveAcIds`) instead of the specific selection made locally in the `AddGroupScreen`.
Suggested fix: Refactor `DashboardProvider.createGroup` to accept an explicit `List<int> acIds` parameter. Pass `_selected.toList()` from the UI so group creation is fully decoupled from the dashboard's filter state.

## frontend/coolsense_app/lib/features/stats/presentation/stats_screen.dart
### Line 7 — UNRESOLVED
> `///     entirely below. Backend TODO: needs a per-AC power ranking endpoint.`
Analysis: The "Top Consumers" section of the mockup is missing entirely because the backend lacks the corresponding endpoint.
Suggested fix: Create a `GET /stats/top-consumers` endpoint in `backend/routers/stats.py` and its corresponding service method to rank ACs by power usage, then build the UI widget to consume this data.

### Line 12 — LIKELY FIXED (safe to delete)
> `/// ASSUMPTIONS (I don't have these files, adjust if wrong):`
Analysis: Refers to the assumption that `AuthProvider` exposes `activeBuildingId`. Tracing to `AuthProvider` confirms it correctly exposes an integer `activeBuildingId`. The assumption turned out accurate, making this comment stale scaffolding.

## frontend/coolsense_app/lib/features/shell/presentation/building_shell.dart
### Line 22 — LIKELY FIXED (safe to delete)
> `/// features/* are built — only Dashboard is real for now.`
Analysis: The `DashboardShell` routing logic has been updated to return real components (`FloorScreen`, `ScheduleListScreen`, and `MembersScreen`). These features have now been built, making this placeholder comment obsolete.

## frontend/coolsense_app/lib/features/onboarding/data/building_api.dart
### Line 4 — NEEDS HUMAN DECISION
> `/// Response shape from POST /building/create — note this is intentionally`
Analysis: Documents that the API intentionally omits full building details in this specific response per API specs. It's a permanent note about data shape design.

## frontend/coolsense_app/lib/features/onboarding/presentation/building_selection_screen.dart
### Line 12 — UNRESOLVED
> `/// ASSUMPTION: the mockup's TopBar has showBack, but in the real app this`
Analysis: It is unclear what the "Back" button should do in the onboarding flow right after login. It is currently treated as a "log out" action.
Suggested fix: Clarify the product requirement on whether the back button should log the user out or be removed entirely. If it should be removed, configure `CoolSenseTopBar` to hide the back button on this screen.

## frontend/coolsense_app/lib/features/floors/presentation/ac_devices_screen.dart
### Line 16, 109, 117 — UNRESOLVED
> `/// TODO: onSettings/onRemote below just show a snackbar placeholder.`
Analysis: The actions to adjust settings or use the remote for a single AC from the Floor view are missing and just show snackbars.
Suggested fix: Wire the buttons to navigate to a per-AC settings screen and the remote view, ensuring the `DashboardProvider` can scope its remote context to a specific `ac.id`.

## frontend/coolsense_app/lib/features/auth/presentation/login_screen.dart
### Line 116 — UNRESOLVED
> `onPressed: null, // TODO: no forgot-password endpoint yet`
Analysis: The forgot password button is a disabled placeholder.
Suggested fix: Implement a `POST /auth/forgot-password` endpoint in `backend/routers/auth.py` and wire it to this button in the UI.

### Line 159 — UNRESOLVED
> `onPressed: null, // TODO: no OAuth flow designed yet`
Analysis: The OAuth login buttons are disabled placeholders.
Suggested fix: Implement OAuth flow endpoints in the backend and wire them to these buttons.

## frontend/coolsense_app/lib/features/auth/domain/user_models.dart
### Line 102 — NEEDS HUMAN DECISION
> `/// after login/onboarding — but note it's per-building, not per-user.`
Analysis: Documentation explaining schema and business logic constraints. No action needed.

## frontend/coolsense_app/lib/features/auth/domain/auth_provider.dart
### Line 238 — LIKELY FIXED (safe to delete)
> `/// NOTE: superseded by completeOnboarding() for the create/join-building`
Analysis: Code trace confirms `markOnboardingComplete()` has zero external callers in the frontend repository. It has been fully replaced by `completeOnboarding()` as the comment predicted, so the method and this comment are dead code and safe to delete.

## Summary
- Total items found: 18
- Unresolved: 9
- Likely fixed (safe to clean up): 4
- Partially addressed: 0
- Needs human decision: 5

## Bug Investigation: AC list not loading on ac_devices_screen.dart

1. **Model Parsing TypeError on `model` Field (Strongest Candidate)**
   - **Evidence**: The backend `AC` model (`backend/models.py`) defines `model` as nullable (`Column(String(50), nullable=True)`). The schema `schema.ACListResponse` defaults `model` to `None`. However, `Ac.fromJson` in `frontend/coolsense_app/lib/features/floors/domain/ac.dart` forcefully casts this field as non-nullable: `model: json['model'] as String`.
   - **Effect**: If the backend returns `null` for `model` (which happens if an AC was created without a model), the `as String` cast throws a `TypeError: type 'Null' is not a subtype of type 'String' in type cast`. The UI catches this in `_load()` and displays it as a generic `_error` message instead of rendering the list of devices.

2. **Backend List Serialization vs. `api_client` Wrapper (Ruled Out)**
   - **Evidence**: The prompt suspected a shape mismatch. `api_client.dart` wraps any `response.data` that is not a `Map<String, dynamic>` into `{'data': data}`. A raw JSON array from the backend is parsed by Dio as a `List<dynamic>`, failing the `is Map` check, and successfully getting wrapped into `{'data': [...]}`.
   - **Effect**: `ac_api.dart` expects this wrapper and explicitly unpacks it with `final list = json['data'] as List;`. The data shape is correctly managed between the layers.

3. **RBAC Scope/Permissions (Ruled Out)**
   - **Evidence**: The endpoint uses `RequireACRead` which invokes `require_permission("ac_device", "read", ...)` in the backend. `rbac.py` grants `Tier.MEMBER`, `Tier.MANAGER`, and `Tier.TECHNICIAN` the `read` permission for `ac_device`.
   - **Effect**: An RBAC 403 Forbidden is not the culprit here, as any building member is authorized to view the devices.
