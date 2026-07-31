"""Populate db with realistic data across every table: users for every role,
multiple buildings per type (for cross-building RBAC testing), memberships
(including an inactive one and a multi-building user), floors, ACs, settings,
30+ days of hourly sensor readings per AC, groups, and invites (including
expired / fully-used / single-use edge cases). Run this after seed.py (which
only creates Role rows).

Requires: pip install faker --break-system-packages
"""

import math
import random
import secrets
from datetime import datetime, timedelta

from faker import Faker

from core.db import SESSION_LOCAL
from core.auth import get_password_hash
from core.logger import get_logger
import models

logger = get_logger("app")

random.seed(42)
fake = Faker()
Faker.seed(42)

# role_name must match seed.py's ROLE_NAMES / core/rbac.py's ROLE_TIER keys exactly
# (username, email, password, role_name, building_key)
USERS = [
    ("admin1", "admin1@coolsense.io", "AdminPass123!", "admin", None),
    ("tech1", "tech1@coolsense.io", "TechPass123!", "technician", "office1"),
    ("officemgr1", "officemgr1@coolsense.io", "MgrPass123!", "officemanager", "office1"),
    ("officemgr2", "officemgr2@coolsense.io", "MgrPass456!", "officemanager", "office2"),
    ("homeowner1", "homeowner1@coolsense.io", "OwnerPass123!", "homeowner", "home1"),
    ("homeowner2", "homeowner2@coolsense.io", "OwnerPass456!", "homeowner", "home2"),
    ("employee1", "employee1@coolsense.io", "EmpPass123!", "employee", "office1"),
    ("employee2", "employee2@coolsense.io", "EmpPass123!", "employee", "office1"),
    ("employee3", "employee3@coolsense.io", "EmpPass789!", "employee", "office2"),
    ("inactive_emp", "inactive_emp@coolsense.io", "GonePass123!", "employee", "office1"),
    ("family1", "family1@coolsense.io",