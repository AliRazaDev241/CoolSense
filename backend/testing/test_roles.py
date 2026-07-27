"""Unit tests for services/roles.py"""
import unittest
from testing.helpers import get_test_db_session
from services.roles import get_role_by_name, get_role_by_id
import models


class TestRoleServices(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

    def tearDown(self):
        self.db.close()

    def test_get_role_by_name_success(self):
        role = get_role_by_name("homeowner", self.db)
        self.assertIsNotNone(role)
        self.assertEqual(role.role_name, "homeowner")

    def test_get_role_by_name_not_found(self):
        role = get_role_by_name("nonexistent_role", self.db)
        self.assertIsNone(role)

    def test_get_role_by_id_success(self):
        existing = get_role_by_name("officemanager", self.db)
        role = get_role_by_id(existing.id, self.db)
        self.assertIsNotNone(role)
        self.assertEqual(role.role_name, "officemanager")

    def test_get_role_by_id_not_found(self):
        role = get_role_by_id(99999, self.db)
        self.assertIsNone(role)


if __name__ == "__main__":
    unittest.main()
