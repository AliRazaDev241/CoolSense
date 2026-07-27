"""
Helper module for unit tests.
Sets up sys.path, in-memory SQLite database, PostgreSQL dialect type adapters for SQLite,
and factory utilities for test data creation.
"""
import sys
import os
from pathlib import Path

# Ensure environment variables are set for tests before importing core modules
os.environ.setdefault("DATABASE_URL", "sqlite:///:memory:")
os.environ.setdefault("SECRET_KEY", "test-secret-key-1234567890-test-key")

# Ensure backend root is in sys.path
BACKEND_DIR = Path(__file__).resolve().parent.parent
if str(BACKEND_DIR) not in sys.path:
    sys.path.insert(0, str(BACKEND_DIR))

import json
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, Session, synonym
from sqlalchemy.types import TypeDecorator, Text
from sqlalchemy.dialects.sqlite.base import SQLiteTypeCompiler

# Teach SQLiteTypeCompiler how to render PostgreSQL JSONB and ARRAY types in DDL
def visit_JSONB(self, type_, **kw):
    return "JSON"

def visit_ARRAY(self, type_, **kw):
    return "TEXT"

SQLiteTypeCompiler.visit_JSONB = visit_JSONB
SQLiteTypeCompiler.visit_ARRAY = visit_ARRAY


class SQLiteArray(TypeDecorator):
    """TypeDecorator that converts Python list <-> JSON string for SQLite ARRAY columns."""
    impl = Text
    cache_ok = True

    def process_bind_param(self, value, dialect):
        if value is not None:
            return json.dumps(value)
        return value

    def process_result_value(self, value, dialect):
        if isinstance(value, str):
            try:
                return json.loads(value)
            except Exception:
                return value
        return value


from core.db import Base
import models

# Set SQLite-compatible type decorators for PostgreSQL ARRAY columns during unit tests
models.Invite.__table__.c.used_by.type = SQLiteArray()
models.Schedule.__table__.c.days_of_week.type = SQLiteArray()

# Add ac_id synonym on SensorReading if not present, enabling services/stats.py and services/sensor_readings.py
# queries to function against device_id in models.py without modifying services production code.
if not hasattr(models.SensorReading, "ac_id"):
    models.SensorReading.ac_id = synonym("device_id")


def get_test_engine():
    """Create a new in-memory SQLite engine with StaticPool for thread-safe test isolation."""
    from sqlalchemy.pool import StaticPool
    engine = create_engine(
        "sqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(bind=engine)
    return engine


def seed_roles(db: Session):
    """Seed standard roles into the test database."""
    role_names = ["homeowner", "officemanager", "familymember", "employee", "technician", "admin"]
    for name in role_names:
        existing = db.query(models.Role).filter(models.Role.role_name == name).first()
        if not existing:
            db.add(models.Role(role_name=name))
    db.commit()


def get_test_db_session() -> Session:
    """Create an in-memory database session with default roles seeded."""
    engine = get_test_engine()
    TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    db = TestingSessionLocal()
    seed_roles(db)
    return db
