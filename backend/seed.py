"""Initialize db tables with roles"""

from core.db import SESSION_LOCAL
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


if __name__ == "__main__":
    seed_roles()
