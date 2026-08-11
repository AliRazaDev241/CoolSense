# Progress Report: CoolSense

## 1. Project Summary
CoolSense is a building management application designed to control and monitor air conditioning units across residential and commercial properties. The system is built on a layered architecture comprising a FastAPI and PostgreSQL backend, a modular Flutter mobile frontend, and an ESP32-based hardware IoT layer for direct AC interfacing. Currently, the core software platform is functional end-to-end across authentication, building/device management, remote control, and analytics; however, hardware integration and app-hardware synchronization remain in progress.

## 2. Implemented Features

### Authentication & Onboarding
- **Register/Login:** Working — Users can register and log in via email and password using JWT.
- **Forgot/Reset Password:** Working — Backend SMTP email sending and frontend deep linking implemented.
- **Building Create/Join:** Working — Users can create new buildings or join existing ones via invite codes.
- **Invite System:** Working — Managers can generate single-use or reusable invite codes (limited to one active invite per building).

### Building & Device Management
- **Floor Management:** Working — Managers can list, add, and delete floors, while viewing aggregate metrics.
- **AC Registration:** Working — ACs can be registered to floors by mapping them to predefined brands.
- **Group Management:** Working — Logical groups of ACs can be created for bulk operations.
- **Member & Access Management:** Working — Members can be listed, added, or revoked based on their tier.

### Dashboard & Remote Control
- **Single AC Control:** Working — Read and update power, temperature, mode, fan speed, and swing for individual ACs.
- **Bulk/Group Control:** Working — Apply bulk settings to multiple ACs simultaneously with `is_mixed` state flagging.
- **Sensor Readings:** Working — View real-time surrounding/outside temp, room humidity, and power usage in the app.

### Scheduling
- **Automation Rules:** Partially working — API and UI for creating and managing time-based automation rules are complete, but background worker execution is pending.

### Analytics & Statistics
- **Building Stats:** Working — Summary of total power usage and active AC count for managers.
- **Trend Filters (1D, 7D, 30D):** Working — Dynamic UI filters based on actual sensor data availability.
- **Historical Trends:** Working — Power trends, floor-based usage distribution, and hourly usage intensity.
- **System Analytics (Admin):** Working — Global device health, user growth, and weekly energy breakdowns.

### Admin & Technician Tools
- **Technician Accounts:** Working — Admins can create and manage technician accounts globally.
- **System Logs:** Working — Admins can view isolated system logs (app, auth, device, error, scheduler) from the dashboard.

### Notifications
- **User Alerts:** Working — Notification bar and manager implemented in the UI menu.

### Hardware / IoT Layer
- **Energy Monitoring:** Working — PZEM-004T V3 tracks voltage, current, power, energy, frequency, and power factor with AC bulb load.
- **Temperature & Humidity:** Working — DHT11 sensing displays readings successfully.
- **IR Capture & Decode:** Working — VS1838B receives and decodes signals, with waveform observation via Serial Plotter.
- **AC Protocol Reverse-Engineering:** Working — Mitsubishi protocol (Power, Mode, Fan, Swing) and 6-button Royal Fan relay decoded and verified. Kenwood protocol identified for Power ON/OFF.
- **IR Transmission:** Working — Commands successfully retransmitted to Mitsubishi AC.
- **Dual-Transmitter Range Fix:** Working — Added a second LED to fix insufficient range from a single IR transmitter.
- **OTP Generation:** Working — LCD-based 6-digit OTP generation for pairing displays correctly.
- **Kenwood Full Control:** Not yet functional — Temperature and other functions beyond Power ON/OFF are incomplete.
- **Universal Brand Decoding:** Not yet functional — Decoding for unknown AC brands is not built.

### Design/Prototype
- **Figma + React Prototype:** Working — Complete prototype covering full app flows built as a parallel design reference.

## 3. Architecture & Engineering Decisions
- **Auth:** JWT-based authentication with secure token storage on the client (`flutter_secure_storage`) and automatic injection into outbound network requests.
  *Reasoning: Ensures stateless, scalable backend authentication while maintaining seamless frontend user sessions.*
- **RBAC:** Four-tier permissions (Admin, Technician, Manager, Member) with building-scoped checks via path, query, or payload parameter resolvers.
  *Reasoning: Provides strict boundaries for multi-tenant data while allowing global roles (Admin/Tech) to bypass building checks, minimizing permission logic duplication.*
- **Layered Backend Architecture:** Strict separation between routers, services, and models, where routers handle orchestration and logging, while services execute database transactions.
  *Reasoning: Maximizes testability, ensures clear failure boundaries, and prevents business logic from leaking into the HTTP layer.*
- **Logging Strategy:** Services raise explicit `HTTPException`s on failure, while routers own the responsibility of logging these outcomes to isolated log files.
  *Reasoning: Keeps service functions pure and ensures consistent, centralized observability at the network edge.*
- **Frontend Modularity:** Feature-first folder structure (separating `data`, `domain`, and `presentation` per feature) coupled with `Provider`-based state management.
  *Reasoning: Scales far better than flat structures by keeping domain logic isolated, allowing multiple developers to work in parallel without merge conflicts.*
- **Loading & UX Patterns:** Implementation of skeleton loading screens and a splash/preload strategy for initial data fetching.
  *Reasoning: Greatly improves perceived performance and prevents jarring blank screens during network latency.*
- **Device Provisioning Model:** Hardware devices initialize as `unclaimed` with a `secret_key` and generate an OTP before being explicitly linked to a logical AC entity in the database.
  *Reasoning: Prevents rogue devices from flooding the network and ensures physical hardware is securely paired to a user's digital profile.*

## 4. Known Issues / Open Problems
- Mobile app/API hardware synchronization is not implemented (commands from the app do not yet reach the physical ESP32).
- Automatic synchronization of physical remote changes with the app is not implemented.
- Kenwood AC full control is incomplete (only Power ON/OFF works).
- Universal decoding for unknown AC brands is unbuilt.
- Background worker execution for scheduled AC automation is pending.

## 5. Next Steps
- Complete the Device 1 / Device 2 hardware communication system (architecture is planned).
- Implement real-time app-to-hardware API communication and sync.
- Develop the background worker for executing scheduled tasks.
- Implement Redis caching for improved backend API performance.
- Add Firebase Authentication as an alternative/supplementary auth method.
- Complete edit account information functionality in the frontend.
- Finalize the app logo design.

## 6. Team Contribution (Reference)
- **Eman:** Built backend and frontend for Admin tools (logs, analytics, technician management) and notifications. Developed backend logic for building creation/joining, the invite system, floor management, and member management.
- **Ali:** Established core project architecture, logging, and documentation for both backend and frontend. Developed backend for stats, remote control, and floors, along with the Manager/Member frontend, skeleton loaders, and splash screens.
- **Rameen:** Designed the full Figma and React app prototypes, and led manual testing. Implemented backend features for SMTP email sending, deep-linking for password reset, and robust error handling.
- **Jaheera:** Led hardware/IoT development including PZEM-004T monitoring, DHT11 sensors, and IR capture/transmission (VS1838B). Reverse-engineered protocols for Mitsubishi, Kenwood, and Royal Fan, implemented dual-transmitter range fixes, and built the LCD OTP generation.