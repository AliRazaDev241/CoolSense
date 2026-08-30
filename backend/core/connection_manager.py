"""In-memory registry of live ESP32 WebSocket connections + command
dispatch/correlation. Lives entirely in-process — no Redis, no
multi-instance support yet (matches the deferred-until-scaling-is-needed
stance already established for the app-side BuildingSocket work in
architecture.md). If the backend ever runs more than one instance, this
whole module needs to move to a shared store; noting that now so it's
not a surprise later.
"""
import asyncio
import uuid
from typing import Optional
from fastapi import WebSocket

# ASSUMPTION: these are the WS message-shape contracts firmware needs to
# implement against — nothing on the ESP side exists yet, so these are
# proposed, not confirmed. Flagging clearly since this is exactly the
# kind of "decision affecting data shape" you asked me to never guess on
# silently.
#
#   ESP -> backend, first frame after connecting (handshake):
#     {"type": "identify", "secret_key": "..."}
#
#   backend -> ESP, command dispatch:
#     {"type": "command", "request_id": "<uuid4>", "changes": {...}}
#
#   ESP -> backend, command reply (must echo request_id):
#     {"request_id": "<uuid4>", "status": "executed" | "failed", "detail": "optional string"}
#
#   backend -> ESP, fire-and-forget push (e.g. right after /device/link):
#     {"type": "linked", "ac_id": ..., "brand_id": ..., "brand_name": ..., "ir_codes": [...]}

DEVICE_COMMAND_TIMEOUT_SECONDS = 3.0
IDENTIFY_TIMEOUT_SECONDS = 5.0


class DeviceConnectionManager:
    def __init__(self) -> None:
        self._connections: dict[int, WebSocket] = {}   # device_id -> live socket
        self._pending: dict[str, asyncio.Future] = {}  # request_id -> in-flight command
        self._loop: Optional[asyncio.AbstractEventLoop] = None

    def bind_loop(self, loop: asyncio.AbstractEventLoop) -> None:
        """Called once from main.py's lifespan, which runs on the main
        event loop — the same loop that owns every WebSocket connection
        and Future this class creates. Sync route handlers (e.g. the
        ac_settings service, which uses a sync SQLAlchemy Session) run in
        FastAPI's threadpool, a DIFFERENT thread with no event loop of
        its own. Without this, calling asyncio.run() from that thread
        would spin up an unrelated loop that can't see these connections
        or futures at all — silently broken, not just slow."""
        self._loop = loop

    # ---- connection lifecycle ----

    async def register(self, device_id: int, websocket: WebSocket) -> None:
        # A device should only ever have one live connection. If an old
        # one is still registered (e.g. ESP reconnected before the old
        # socket's disconnect was processed), close it out.
        existing = self._connections.get(device_id)
        if existing is not None and existing is not websocket:
            try:
                await existing.close()
            except Exception:
                pass
        self._connections[device_id] = websocket

    def unregister(self, device_id: int, websocket: WebSocket) -> None:
        # Only remove if it's still the same socket — guards against a
        # late-arriving disconnect from an old connection clobbering a
        # newer one that already replaced it in register().
        if self._connections.get(device_id) is websocket:
            del self._connections[device_id]

    def is_connected(self, device_id: int) -> bool:
        return device_id in self._connections

    # ---- inbound: route a reply to its in-flight command ----

    def resolve_pending(self, request_id: str, payload: dict) -> bool:
        """Returns False if nothing is waiting on this request_id (already
        timed out, or an unsolicited/duplicate reply) so the caller can
        log-and-ignore instead of erroring."""
        future = self._pending.get(request_id)
        if future is None or future.done():
            return False
        future.set_result(payload)
        return True

    # ---- outbound: fire-and-forget push (no reply expected) ----

    async def push(self, device_id: int, message: dict) -> bool:
        websocket = self._connections.get(device_id)
        if websocket is None:
            return False
        try:
            await websocket.send_json(message)
            return True
        except Exception:
            return False

    # ---- outbound: command with request/response correlation ----

    async def send_command(self, device_id: int, changes: dict) -> tuple[bool, str, Optional[str]]:
        """Returns (executed, delivery_status, detail) — same shape the
        ac_settings service already expects from the old HTTP stub, so
        callers don't need to change."""
        websocket = self._connections.get(device_id)
        if websocket is None:
            return False, "no_communication", "Device has no active WebSocket connection"

        request_id = str(uuid.uuid4())
        future: asyncio.Future = asyncio.get_running_loop().create_future()
        self._pending[request_id] = future

        try:
            await websocket.send_json({
                "type": "command",
                "request_id": request_id,
                "changes": changes,
            })
        except Exception as e:
            self._pending.pop(request_id, None)
            return False, "no_communication", f"Failed to send: {e}"

        try:
            result = await asyncio.wait_for(future, timeout=DEVICE_COMMAND_TIMEOUT_SECONDS)
        except asyncio.TimeoutError:
            return False, "no_communication", "Device did not respond in time"
        finally:
            self._pending.pop(request_id, None)

        if result.get("status") == "executed":
            return True, "executed", None
        return False, "failed", result.get("detail", "Device reported failure")

    # ---- sync bridge for FastAPI's sync route handlers ----

    def send_command_sync(self, device_id: int, changes: dict) -> tuple[bool, str, Optional[str]]:
        """Call this from SYNC code (e.g. services/ac_settings.py). See
        bind_loop() for why this can't just be asyncio.run()."""
        if self._loop is None:
            return False, "no_communication", "Connection manager not bound to an event loop yet"
        future = asyncio.run_coroutine_threadsafe(
            self.send_command(device_id, changes), self._loop
        )
        try:
            # Small buffer over the internal timeout — wait_for inside
            # send_command is what should actually fire first.
            return future.result(timeout=DEVICE_COMMAND_TIMEOUT_SECONDS + 1.0)
        except Exception as e:
            return False, "no_communication", f"Dispatch failed: {e}"

    def push_sync(self, device_id: int, message: dict) -> bool:
        if self._loop is None:
            return False
        future = asyncio.run_coroutine_threadsafe(self.push(device_id, message), self._loop)
        try:
            return future.result(timeout=2.0)
        except Exception:
            return False


# Singleton shared by main.py (binds the loop), routers/device.py (the WS
# endpoint), and services/device.py (send_command_to_device, link push).
connection_manager = DeviceConnectionManager()