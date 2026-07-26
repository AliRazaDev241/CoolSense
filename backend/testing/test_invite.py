"""Unit tests for services/invite.py"""
import unittest
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.invite import generate_invite_code, create_invite, get_active_invite
from schema import InviteCreate
import models


class TestInviteService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()
        self.user = models.User(username="inv_owner", email="inv_owner@test.com", password_hash="h")
        self.db.add(self.user)
        self.db.flush()

        self.building = models.Building(owner_user_id=self.user.id, type="home", name="B", address="A", city="C", country="C")
        self.db.add(self.building)
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_generate_invite_code(self):
        code = generate_invite_code()
        self.assertIsInstance(code, str)
        self.assertEqual(len(code), 6)
        self.assertTrue(code.isupper())

    def test_create_invite_and_get_active_invite(self):
        inv_data = InviteCreate(building_id=self.building.id, invite_type="reusable", max_uses=10)
        invite = create_invite(inv_data, self.user, self.db)
        self.assertIsNotNone(invite.id)
        self.assertEqual(invite.status, "pending")

        fetched = get_active_invite(self.building.id, self.db)
        self.assertEqual(fetched.id, invite.id)

    def test_create_invite_updates_existing_pending(self):
        inv1 = InviteCreate(building_id=self.building.id, invite_type="reusable", max_uses=5)
        created1 = create_invite(inv1, self.user, self.db)

        inv2 = InviteCreate(building_id=self.building.id, invite_type="reusable", max_uses=20)
        updated = create_invite(inv2, self.user, self.db)

        self.assertEqual(created1.id, updated.id)
        self.assertEqual(updated.max_uses, 20)

    def test_create_invite_nonexistent_building_raises_404(self):
        inv_data = InviteCreate(building_id=99999, invite_type="reusable")
        with self.assertRaises(HTTPException) as ctx:
            create_invite(inv_data, self.user, self.db)
        self.assertEqual(ctx.exception.status_code, 404)

    def test_get_active_invite_not_found_raises_404(self):
        with self.assertRaises(HTTPException) as ctx:
            get_active_invite(self.building.id, self.db)
        self.assertEqual(ctx.exception.status_code, 404)


if __name__ == "__main__":
    unittest.main()
