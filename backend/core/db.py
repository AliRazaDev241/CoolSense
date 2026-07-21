"""Setup for database connection that other modules use"""

from pathlib import Path
import os
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker, declarative_base
from dotenv import load_dotenv

from core.logger import get_logger

logger = get_logger("app")

load_dotenv(dotenv_path=Path(__file__).parent.parent.parent / ".env")

DATABASE_URL = os.getenv("DATABASE_URL")
if not DATABASE_URL:
    raise RuntimeError("DATABASE_URL not set in .env")

engine = create_engine(DATABASE_URL, pool_pre_ping=True, pool_recycle=300)

try:
    with engine.connect() as conn:
        conn.execute(text("SELECT 1"))
    logger.info("Database connection established successfully")
except Exception as e:
    logger.critical("Database connection failed: %s", e)
    raise

SESSION_LOCAL = sessionmaker(bind=engine)
Base = declarative_base()


def get_db():
    """Called when the database needs to be accessed"""
    db = SESSION_LOCAL()
    try:
        yield db
        logger.debug("Database session opened")
    except Exception as e:
        logger.error("Database session error: %s", e)
        db.rollback()
        raise
    finally:
        db.close()
        logger.debug("Database session closed")
