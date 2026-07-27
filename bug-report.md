w# Codebase Audit Report

## 1. Missing `outside_temperature` in SensorReading model
- **Category:** [doc-drift] / [code-bug]
- **Layer:** schema
- **Location:** `backend/models.py` (Line 232) vs `prd.md` (Line 31) and `backend/schema.py` (Line 275)
- **Severity:** major
- **Proposed Fix:** Add `outside_temperature = Column(Numeric(5, 2), nullable=True)` to the `SensorReading` model in `models.py` so that it properly aligns with the PRD specification and the `SensorReadingResponse` Pydantic schema.

## 2. Undocumented `energy_usage` field in SensorReading model
- **Category:** [doc-drift]
- **Layer:** schema
- **Location:** `backend/models.py` (Line 240) vs `prd.md` (Line 31) and `backend/schema.py` (Line 271)
- **Severity:** minor
- **Proposed Fix:** Either update `prd.md` and the `SensorReadingResponse` Pydantic schema to include `energy_usage`, or remove it from the database model in `models.py` if it is no longer required.

## 3. Double `__repr__` and invalid attribute reference in SensorReading model
- **Category:** [code-bug]
- **Layer:** schema
- **Location:** `backend/models.py` (Lines 254-262)
- **Severity:** minor
- **Proposed Fix:** Remove the duplicate `__repr__` method definition on the `SensorReading` model. The second method incorrectly references `self.ac_id`, which is not a valid attribute on the model (`device_id` is used instead).

## 4. Fatal crash in SensorReadings service due to non-existent `ac_id` field
- **Category:** [code-bug]
- **Layer:** service
- **Location:** `backend/services/sensor_readings.py` (Lines 13 and 31) and `backend/services/stats.py`
- **Severity:** critical
- **Proposed Fix:** Update the `SensorReading` SQLAlchemy model in `models.py` to use `ac_id = Column(Integer, ForeignKey("ac.id"...))` to match the service and schema expectations, OR update the service layer queries to correctly join through the `Device` model using `device_id`. As it stands, any query referencing `SensorReading.ac_id` will crash because the attribute does not exist.

## 5. Missing System Logs Retrieval endpoints for Administration
- **Category:** [missing-feature]
- **Layer:** router
- **Location:** Missing in codebase vs `prd.md` (Line 60)
- **Severity:** major
- **Proposed Fix:** Create a `backend/routers/logs.py` router and a corresponding service that allows administrators to retrieve the specified system logs (app, auth, device, error, scheduler) as described in the PRD for debugging and auditing.

## 6. Missing Active Device Monitoring for Building Manager
- **Category:** [missing-feature]
- **Layer:** router / service
- **Location:** Missing in `backend/routers/stats.py` and `backend/services/stats.py` vs `prd.md` (Line 52)
- **Severity:** major
- **Proposed Fix:** Implement a new endpoint in `stats.py` (e.g., `/stats/health`) that returns active device monitoring and health status checks for ACs within the manager's building, as the current endpoints only provide aggregated stats, trends, and comparisons.

## 7. Missing Device Registry endpoints for Admins and Technicians
- **Category:** [missing-feature]
- **Layer:** router / service
- **Location:** Missing in codebase vs `prd.md` (Line 11) and `backend/core/rbac.py`
- **Severity:** major
- **Proposed Fix:** Create a `backend/routers/devices.py` router and service to expose endpoints for reading and managing the device registry. Although the `Device` model and RBAC permissions (`device_registry`) exist, there is no HTTP layer to allow Technicians and Admins to interact with the device registry across buildings.
