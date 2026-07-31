from core.db import engine, Base
import models
from core.logger import get_logger
from seed import seed_roles, seed_indexes
from populate_db import populate_db

logger = get_logger("app")


def reset_db():
    logger.info("Dropping all tables...")
    Base.metadata.drop_all(bind=engine)
    logger.info("Creating all tables...")
    Base.metadata.create_all(bind=engine)
    logger.info("Database reinitialized successfully")


if __name__ == "__main__":
    reset_db()
    seed_roles()
    populate_db()
    seed_indexes()