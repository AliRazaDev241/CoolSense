"""Initialize db tables with roles and performance indexes"""

from sqlalchemy import text

from core.db import SESSION_LOCAL, engine
from models import Role
from core.logger import get_logger

logger = get_logger("app")

ROLE_NAMES = [
    "admin",
    "technician",
    "officemanager",
    "homeowner",
    "employee",
    "familymember",
]

# Indexes that fill gaps left by the unique constraints already declared
# in models.py — mostly reverse-direction and filtered lookups used by
# api.md's endpoints. Idempotent (IF NOT EXISTS), safe to re-run.
INDEXES = [
    # members: unique(building_id, user_id) covers "is user X a member of
    # building Y" but not "all buildings user X belongs to" — needed for
    # multi-building members (see multi1 in populate_db.py).
    ("idx_members_user_id",
     "CREATE INDEX IF NOT EXISTS idx_members_user_id ON members (user_id)"),

    # members: GET /building/{id}/members and remove-member both filter
    # active members per building.
    ("idx_members_building_active",
     "CREATE INDEX IF NOT EXISTS idx_members_building_active "
     "ON members (building_id, is_active)"),

    # invites: GET /invite?building_id=... (manager's invite list) filters
    # building_id + status (pending vs expired/accepted/cancelled).
    ("idx_invites_building_status",
     "CREATE INDEX IF NOT EXISTS idx_invites_building_status "
     "ON invites (building_id, status)"),

    # ac: GET /ac/floor/{floor_id} — nothing currently covers this.
    ("idx_ac_floor_id",
     "CREATE INDEX IF NOT EXISTS idx_ac_floor_id ON ac (floor_id)"),

    # group_members: unique(group_id, ac_id) covers "ACs in group X" but
    # not "groups containing AC X" — needed on AC delete / bulk update.
    ("idx_group_members_ac_id",
     "CREATE INDEX IF NOT EXISTS idx_group_members_ac_id "
     "ON group_members (ac_id)"),

    # sensor_readings: hottest table in the schema. Every stats/* endpoint
    # and GET /sensor_readings filter by device_id + a 1D/7D/30D timestamp
    # window. DESC matches "most recent first" reads.
    ("idx_sensor_readings_device_timestamp",
     "CREATE INDEX IF NOT EXISTS idx_sensor_readings_device_timestamp "
     "ON sensor_readings (device_id, timestamp DESC)"),

    # sensor_readings: admin-only global analytics scan ALL devices over
    # a date range with no device_id filter — needs timestamp alone.
    ("idx_sensor_readings_timestamp",
     "CREATE INDEX IF NOT EXISTS idx_sensor_readings_timestamp "
     "ON sensor_readings (timestamp)"),

    # scheduled_acs: unique(schedule_id, ac_id) covers "ACs on schedule X"
    # but not "schedules targeting AC X" — needed on AC/floor delete.
    ("idx_scheduled_acs_ac_id",
     "CREATE INDEX IF NOT EXISTS idx_scheduled_acs_ac_id "
     "ON scheduled_acs (ac_id)"),

    # building: not hit by a current endpoint, but cheap on a tiny table
    # and a natural future lookup ("buildings I own").
    ("idx_building_owner_user_id",
     "CREATE INDEX IF NOT EXISTS idx_building_owner_user_id "
     "ON building (owner_user_id)"),
]


def seed_roles():
    db = SESSION_LOCAL()

    try:
        logger.info("Starting role seeding...")

        existing_names = {r.role_name for r in db.query(Role.role_name).all()}
        missing = [name for name in ROLE_NAMES if name not in existing_names]

        if not missing:
            logger.info("All roles already exist — skipping seed")
            return

        db.add_all([Role(role_name=name) for name in missing])
        db.commit()

        logger.info("Seeded roles: %s", missing)

    except Exception as e:
        db.rollback()
        logger.error("Role seeding failed: %s", e)
        raise

    finally:
        db.close()
        logger.debug("Database session closed")


def seed_indexes():
    """Creates indexes not already covered by unique constraints in
    models.py. Run AFTER populate_db() so bulk inserts (e.g. 31 days of
    hourly sensor readings) aren't slowed by index maintenance on every
    row."""
    try:
        logger.info("Starting index creation...")

        with engine.begin() as conn:
            for name, ddl in INDEXES:
                conn.execute(text(ddl))
                logger.info("Ensured index: %s", name)

        logger.info("Index creation complete.")

    except Exception as e:
        logger.error("Index creation failed: %s", e)
        raise


if __name__ == "__main__":
    seed_roles()
    seed_indexes()