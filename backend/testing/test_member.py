"""Unit tests for services/member.py"""
import unittest
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.member import (
    require_member,
    get_grouped_members,
    get_member_by_id,
    remove_member,
)
import models


class TestMemberService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

        self.manager = models.User(username="manager", email="mgr@test.com", password_hash="h")
        self.member_user = models.User(username="regular", email="reg@test.com", password_hash="h", onboarding_completed=True)
        self.db.add_all([self.manager, self.member_user])
        self.db.flush()

        self.building = models.Building(owner_user_id=self.manager.id, type="home", name="B", address="A", city="C", country="C")
        self.db.add(self.building)
        self.db.flush()

        self.mgr_role = self.db.query(models.Role).filter(models.Role.role_name == "homeowner").first()
        self.mem_role = self.db.query(models.Role).filter(models.Role.role_name == "familymember").first()

        self.mgr_member = models.Member(building_id=self.building.id, user_id=self.manager.id, role_id=self.mgr_role.id, is_active=True)
        self.reg_member = models.Member(building_id=self.building.id, user_id=self.member_user.id, role_id=self.mem_role.id, is_active=True)
        self.db.add_all([self.mgr_member, self.reg_member])
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_require_member_success_and_forbidden(self):
        m = require_member(self.building.id, self.manager, self.db)
        self.assertEqual(m.user_id, self.manager.id)

        outsider = models.User(username="outsider", email="out@test.com", password_hash="h")
        self.db.add(outsider)
        self.db.commit()

        with self.assertRaises(HTTPException) as ctx:
            require_member(self.building.id, outsider, self.db)
        self.assertEqual(ctx.exception.status_code, 403)

    def test_get_grouped_members(self):
        mgr, members = get_grouped_members(self.building.id, self.db)
        self.assertEqual(mgr[1].username, "manager")
        self.assertEqual(len(members), 1)
        self.assertEqual(members[0][1].username, "regular")

        _, filtered = get_grouped_members(self.building.id, self.db, search="reg")
        self.assertEqual(len(filtered), 1)

        _, filtered_empty = get_grouped_members(self.building.id, self.db, search="nonexistent")
        self.assertEqual(len(filtered_empty), 0)

    def test_get_member_by_id(self):
        m = get_member_by_id(self.reg_member.id, self.building.id, self.db)
        self.assertEqual(m.id, self.reg_member.id)

        with self.assertRaises(HTTPException) as ctx:
            get_member_by_id(99999, self.building.id, self.db)
        self.assertEqual(ctx.exception.status_code, 404)

    def test_remove_member_success(self):
        removed = remove_member(self.building.id, self.reg_member.id, self.manager, self.db)
        self.assertFalse(removed.is_active)
        self.assertFalse(self.member_user.onboarding_completed)

    def test_remove_member_manager_cannot_be_removed(self):
        with self.assertRaises(HTTPException) as ctx:
            remove_member(self.building.id, self.mgr_member.id, self.manager, self.db)
        self.assertEqual(ctx.exception.status_code, 400)

    def test_remove_member_by_non_manager_raises_403(self):
        with self.assertRaises(HTTPException) as ctx:
            remove_member(self.building.id, self.reg_member.id, self.member_user, self.db)
        self.assertEqual(ctx.exception.status_code, 403)


if __name__ == "__main__":
    unittest.main()
