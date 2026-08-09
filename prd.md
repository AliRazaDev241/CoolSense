# Product Requirements Document (PRD)

## Product Overview
CoolSense is a building management application designed to control and monitor air conditioning (AC) units. It supports residential ("home") and commercial ("office") buildings and features role-based access control (RBAC) to differentiate between owners, managers, members, technicians, and system administrators. The product allows users to group ACs, control settings in bulk, monitor sensor data, create automated schedules, and review power consumption statistics.

## Current Roles and Permissions (RBAC)
The platform categorizes users into internal (building-specific) and global roles.

**Global Roles (No specific building association):**
- **Admin**: Can manage firmware, device registry, system health, technician accounts, and monitor devices globally.
- **Technician**: Can read device registries and manage AC devices across buildings.

**Building-Specific Roles (Tiers):**
- **Manager** (Homeowner or Office Manager): Full control over their building. Can create/delete floors, groups, and ACs, adjust AC settings, manage schedules, view reports, and invite/remove members.
- **Member** (Employee or Family Member): Limited control. Can view building structure (floors/ACs), read sensor data, and change AC settings. Cannot create floors/groups, view reports, or invite users.

## Core Features (Currently Implemented)

### 1. Authentication and Onboarding
- **Account Management**: Users can register and log in via email and password.
- **Building Setup**: A new user can create a building (home or office), becoming its Manager.
- **Joining a Building**: Users can join an existing building using an invite code (single-use or reusable).

### 2. Dashboard & Remote Control
- **AC Discovery**: Users can view the structural layout of their building by querying floors and the AC devices assigned to those floors.
- **Group Management**: Managers can create and delete logical groups of ACs for bulk operation.
- **Settings Control**: 
  - Read current settings (power, temperature, mode, fan speed, swing, eco mode) for a single AC.
  - Read aggregated settings for multiple ACs (flags `is_mixed` when states differ).
  - Apply bulk updates to multiple ACs simultaneously.
- **Sensor Readings**: Users can view real-time data including surrounding/outside temperature, room humidity, power usage, current consumption, and voltage for individual or groups of ACs.

### 3. Floor Management & Device Provisioning
- **View Floors**: Any member can list floors and view metrics (total, active, idle ACs, and average temperature).
- **Edit Floors**: Managers can create new floors and delete existing ones.
- **AC Registration**: Managers and technicians can register new ACs, update details (device name, brand, model), and remove ACs from a floor. While the API accepts `brand` as a string, it must map to an existing brand in the fixed `brands` lookup table (Foreign Key constraint in the database). Unknown brands will be rejected.
- **Device Provisioning Flow**: The platform supports an ESP32 hardware device provisioning flow. Devices start as `unclaimed` and initialize using a `secret_key` and optional `invite_code`. They are later claimed and linked to a logical `ac_id` via a device linking request. Once linked, the devices emit sensor readings that also double as a continuous device heartbeat.

### 4. Members & Invites
- **Invites**: Managers can generate single-use or reusable invite codes (with expiration dates and use limits) to bring new members into their building.
- **Member Roster**: Members can view a directory of everyone in the building.
- **Access Revocation**: Managers can remove members from the building.

### 5. Scheduling
- **Automation**: Managers can create, list, edit, and delete schedules.
- **Capabilities**: A schedule targets specific ACs, triggering at a set `start_time` and concluding at `end_time` on designated days of the week, applying a predefined state (power, temperature, mode, fan speed, eco mode).

### 6. Analytics and Statistics
- **Building Stats (Manager Only)**: 
  - Summary of total power usage and active AC count.
  - Trend filters based on data availability (1D, 7D, 30D). A filter is only made available in the UI if there is at least one sensor reading recorded within that specific time window for the building's ACs.
  - Historical power trends, usage distribution across floors, and hourly usage intensity.
  - Active device monitoring and health status checks.
- **System Analytics (Admin Only)**:
  - Device health overview (total/online devices, daily energy).
  - User growth analytics (signups over time).
  - Weekly system-wide energy breakdowns (average, peak, lowest).

### 7. Administration
- **Technician Management**: Admins can create, update, and delete technician accounts.
- **System Logs**: Admins can retrieve various system logs (app, auth, device, error, scheduler) for debugging and auditing.
