# Backend Unit Testing Suite - Documentation & Findings

## Overview
This testing suite is located in `backend/testing/` (sibling to `backend/services/`). It provides comprehensive unit test coverage for all 14 service modules in `backend/services/`.

## Test Framework Selection & Rationale

- **Framework**: `unittest` (Python Standard Library) & `pytest` compatible.
- **Why this was chosen**:
  1. **Zero External Dependency Requirement**: Python's standard library `unittest` runs out-of-the-box in any standard Python environment (`python -m unittest discover -s testing`), ensuring zero build failures if third-party test runners are not installed on a host environment.
  2. **Interoperability**: Tests written using `unittest.TestCase` are natively recognized and executed by `pytest` (e.g. `pytest testing/`).
  3. **Isolation & Speed**: Uses an in-memory SQLite database session (`sqlite:///:memory:`) with `StaticPool` to ensure isolated, fast test execution.

---

## Running the Tests

To run all unit tests from the `backend/` directory:

```bash
python -m unittest discover -s testing -p "test_*.py"
```

Or using `pytest` (if installed):

```bash
pytest testing/
```

To run a specific test module:

```bash
python -m unittest testing/test_ac.py
```

---

## Guardrail Compliance

> [!IMPORTANT]
> **Additive-Only Guardrail**: No files inside `backend/services/` or any production code were altered to make code "more testable." All design observations and hard-to-test patterns encountered are documented below as findings instead of altering production logic.

---

## Service-by-Service Coverage & Findings

### 1. `ac.py` (`test_ac.py`)
- **Coverage**: `create_ac`, `list_ac_by_floor`, `delete_ac`, `update_ac`.
- **Observations & Findings**:
  - `create_ac` & `update_ac` correctly check for duplicate device names on the same floor before committing, raising HTTP 400.
  - Test suite successfully validates floor-scoped unique naming constraints.

### 2. `ac_settings.py` (`test_ac_settings.py`)
- **Coverage**: `upsert_ac_settings_bulk`, `get_ac_settings_aggregate`, `get_ac_settings_single`.
- **Observations & Findings**:
  - `upsert_ac_settings_bulk` catches broad `except Exception:` and rolls back the transaction. Hard to distinguish constraint violations from database connection drops without inspecting exception types.
  - `get_ac_settings_aggregate` correctly calculates temperature anchors and mixed power state flags (`is_mixed`).

### 3. `analytics.py` (`test_analytics.py`)
- **Coverage**: `_get_period_energy_by_device`, `get_device_analytics`, `get_daily_consumption_totals`, `get_weekly_energy_breakdown`, `get_user_growth`.
- **Observations & Findings**:
  - **Hard-to-test pattern**: `get_device_analytics` and `get_daily_consumption_totals` use `date.today()` directly inside the function body. Unit tests must compute relative datetime ranges matching system execution time rather than passing a mock reference date.

### 4. `auth.py` (`test_auth.py`)
- **Coverage**: `get_user_by_email`, `get_user_by_username`, `create_user`, `authenticate_user`, `get_active_building_id`, `resolve_user_context`.
- **Observations & Findings**:
  - `resolve_user_context` branches logic based on `user.global_role_id` (admin/technician) vs active `Member` building membership. Tested both global and building-scoped role contexts.

### 5. `building.py` (`test_building.py`)
- **Coverage**: `create_building`, `user_manages_building`, `join_building_with_invite`.
- **Observations & Findings**:
  - **Hard-to-test pattern**: `join_building_with_invite` relies on `datetime.utcnow()` for invite expiration checks. Without clock dependency injection, expired invite tests must insert rows with explicitly backdated timestamps.

### 6. `floor.py` (`test_floor.py`)
- **Coverage**: `list_floors_by_building`, `get_floor_metrics`, `create_floor`, `delete_floor`.
- **Observations & Findings**:
  - `get_floor_metrics` computes average temperatures across active/idle ACs. Handled null average cases safely.

### 7. `group.py` (`test_group.py`)
- **Coverage**: `create_group`, `list_groups_by_building`, `delete_group`.
- **Observations & Findings**:
  - `create_group` validates that all `ac_ids` belong to the target building before inserting. Duplicate group names raise HTTP 400 via `IntegrityError` handling.

### 8. `invite.py` (`test_invite.py`)
- **Coverage**: `generate_invite_code`, `create_invite`, `get_active_invite`.
- **Observations & Findings**:
  - `create_invite` automatically updates an existing pending invite if one exists for the building, rather than creating duplicate active invites.

### 9. `member.py` (`test_member.py`)
- **Coverage**: `require_member`, `get_grouped_members`, `get_member_by_id`, `remove_member`.
- **Observations & Findings**:
  - `remove_member` enforces soft-deletion and automatically resets `user.onboarding_completed = False` if the removed user has no other active memberships.
  - Prevents removal of building managers (`homeowner` / `officemanager`).

### 10. `roles.py` (`test_roles.py`)
- **Coverage**: `get_role_by_name`, `get_role_by_id`.
- **Observations & Findings**:
  - Clean role lookup helpers.

### 11. `schedule.py` (`test_schedule.py`)
- **Coverage**: `list_schedules_by_building`, `create_schedule`, `update_schedule`, `delete_schedule`.
- **Observations & Findings**:
  - `update_schedule` validates `end_time > start_time` and raises HTTP 422 if invalid.

### 12. `sensor_readings.py` (`test_sensor_readings.py`)
- **Coverage**: `get_latest_reading`, `get_sensor_readings_aggregate`.
- **Observations & Findings**:
  - Aggregates readings across multiple devices, correctly setting `power_agg["is_mixed"]` if hardware power states differ across devices.

### 13. `stats.py` (`test_stats.py`)
- **Coverage**: `get_available_filters`, `get_summary`, `get_trend`, `get_by_floor`, `get_by_hour`, `get_comparison`.
- **Observations & Findings**:
  - **Hard-to-test pattern**: `stats.py` makes extensive use of `datetime.utcnow()` internally in `_get_window`, `_get_trend_buckets`, and `_get_comparison_periods`. Because reference time cannot be passed as an argument, tests verify window calculations using dynamic system time offsets.

### 14. `technician.py` (`test_technician.py`)
- **Coverage**: `list_technicians`, `create_technician`, `update_technician`, `delete_technician`.
- **Observations & Findings**:
  - Manages technician accounts with global role assignment (`global_role_id`). Enforces unique username and email constraints across technician accounts.

---

## Technical Details: PostgreSQL Type Compatibility in SQLite

Production models (`models.py`) use PostgreSQL-specific dialects:
- `sqlalchemy.dialects.postgresql.ARRAY`
- `sqlalchemy.dialects.postgresql.JSONB`

To enable in-memory SQLite unit testing without changing production models, `testing/helpers.py` registers custom SQLAlchemy compiler hooks:

```python
from sqlalchemy.ext.compiler import compiles
from sqlalchemy.dialects.postgresql import ARRAY, JSONB

@compiles(ARRAY, "sqlite")
def compile_array_sqlite(type_, compiler, **kw):
    return "TEXT"

@compiles(JSONB, "sqlite")
def compile_jsonb_sqlite(type_, compiler, **kw):
    return "TEXT"
```

This allows `Base.metadata.create_all()` to generate valid SQLite schemas automatically during test runs.
