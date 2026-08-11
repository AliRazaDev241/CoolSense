# CoolSense Architecture

## 1. High-Level Overview
CoolSense is split into a Python backend (FastAPI) and a Flutter mobile application frontend. The system relies on a layered structure where routing/HTTP concerns are heavily decoupled from database and business logic.

## 2. Backend Architecture

### Directory Structure
```text
backend/
├── core/         # Core infrastructure
│   ├── auth.py              # Password hashing, JWT creation/verification, and current-user dependency
│   ├── db.py                # Database connection setup, engine initialization, and session dependency
│   ├── logger.py            # Logging configuration routing logs to dedicated files (app, auth, device, etc.)
│   ├── rbac.py              # Role-Based Access Control mapping tiers to permissions via FastAPI dependencies
│   └── resource_resolver.py # Extracts building_id for RBAC from paths (e.g., resolve_building_id_from_path), queries (e.g., resolve_building_id_from_ac_ids_query), and payloads
├── logs/         # Output directory for application and system logs
├── routers/      # HTTP layer (orchestration, validation, and logging ONLY). Includes modules: ac, ac_settings, analytics, auth, brands, building, device, floor, group, invite, logs, member, notifications, schedule, sensor_readings, stats, technician.
├── services/     # Business and database logic (queries, commits, rollbacks, exceptions)
├── models.py     # SQLAlchemy ORM models
└── schema.py     # Pydantic models for request/response validation
```

### Key Patterns & Rules
- **Separation of Concerns:** 
  - `routers/` handles HTTP requests, invokes `services/`, and handles logging. Routers **never** contain database queries.
  - `services/` execute queries, manage transactions, and raise `HTTPException` on failure. Services **never** log outcomes.
- **Dependency Injection (RBAC):**
  - Fine-grained RBAC is applied directly to routes using FastAPI's `Depends()`.
  - Permissions are mapped via a `PERMISSIONS` dictionary in `core/rbac.py` based on standard `Tier` enums (ADMIN, TECHNICIAN, MANAGER, MEMBER).
  - Global roles (Admin, Technician) bypass building membership checks.
  - Building-specific checks use parameter resolvers in `core/resource_resolver.py` to extract context from requests and verify a user's active membership in that building. Mismatching these resolvers is a common source of 403 bugs. They are strictly split by extraction source:
    - **Path-based resolvers:** Extract from URL paths (e.g., `resolve_building_id_from_path`, `resolve_building_id_from_floor`).
    - **Query-based resolvers:** Extract from URL query strings (e.g., `resolve_building_id_from_ac_ids_query`, `resolve_building_id_from_query`).
    - **Payload-based resolvers:** Extract from POST/PUT/PATCH bodies (e.g., `resolve_building_id_from_ac_create`, `resolve_building_id_from_ac_settings_bulk`).
- **Error Handling:** Services raise standard HTTP exceptions (e.g., 400, 403, 404, 422), which propagate to the router for logging and returning to the client.

## 3. Frontend Architecture

### Directory Structure
```
lib/
├── core/         # App-wide infrastructure
│   ├── constants/ # Global settings (e.g., app_constants.dart)
│   ├── network/   # API client (Dio wrappers with automatic JWT injection)
│   └── theme/     # UI themes and controllers
├── features/     # Feature-driven modules
│   ├── analytics/ # Admin system analytics
│   ├── auth/      # Login, Registration, and JWT storage
│   ├── dashboard/ # AC control, settings, sensor reading
│   ├── floors/    # Floor management
│   ├── logs/      # Admin system logs
│   ├── members/   # Roster and Invites
│   ├── notifications/# User alerts and notifications
│   ├── onboarding/# Building creation and joining
│   ├── schedule/  # Automation scheduling
│   ├── shell/     # App shell and navigation
│   ├── stats/     # Analytics and reporting
│   └── technician/# Admin technician management
└── shared/       # Reusable components
    └── ui/        # Shared widgets (buttons, top bars, bottom nav, sidebars)
```

### Key Patterns & Rules
- **State Management:** Uses `Provider` for stateless singletons (like `ApiClient` and API wrappers) and `ChangeNotifierProvider` for stateful data (like `AuthProvider` and `ThemeController`).
- **Feature-Based Modularity:** Code is grouped by domain (e.g., `auth`, `dashboard`, `stats`) containing its own `data`, `domain`, and `presentation` layers.
- **Authentication & RBAC:**
  - JWT tokens are securely stored and automatically injected into outbound requests.
  - Roles are resolved dynamically per building (`/building/{id}/my-role`) and restrict access to UI elements (e.g., hiding the Stats tab for Members).
  - Users are associated with exactly **one** building, eliminating the need for complex multi-building state logic on the frontend.
