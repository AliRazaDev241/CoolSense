"""Unit tests for services/building.py"""
import unittest
from datetime import datetime, timedelta
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.building import (
    create_building,
    user_manages_building,
    join_building_with_invite,
)
from schema import BuildingCreate
import models


class TestBuildingService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()
        self.owner = models.User(username="b_owner", email="b_owner@test.com", password_hash="h")
        self.db.add(self.owner)
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_create_building_home_and_office(self):
        home_data = BuildingCreate(type="home", name="My Villa", address="123 St", city="NY", country="USA")
        b_home = create_building(home_data, self.owner, self.db)
        self.assertEqual(b_home.name, "My Villa")
        self.assertTrue(self.owner.onboarding_completed)
        self.assertTrue(user_manages_building(self.owner.id, b_home.id, self.db))

        office_data = BuildingCreate(type="office", name="HQ Tower", address="456 Ave", city="LA", country="USA")
        b_office = create_building(office_data, self.owner, self.db)
        self.assertEqual(b_office.name, "HQ Tower")
        self.assertTrue(user_manages_building(self.owner.id, b_office.id, self.db))

    def test_user_manages_building_false_for_non_manager(self):
        b = create_building(BuildingCreate(type="home", name="Villa", address="A", city="C", country="C"), self.owner, self.db)
        non_manager = models.User(username="other", email="other@test.com", password_hash="h")
        self.db.add(non_manager)
        self.db.commit()

        self.assertFalse(user_manages_building(non_manager.id, b.id, self.db))

    def test_join_building_with_invite_success(self):
        b = create_building(BuildingCreate(type="home", name="Villa", address="A", city="C", country="C"), self.owner, self.db)
        role = self.db.query(models.Role).filter(models.Role.role_name == "familymember").first()

        invite = models.Invite(
            building_id=b.id,
            invited_by=self.owner.id,
            role_id=role.id,
            invite_code="CODE123",
            invite_type="reusable",
            status="pending",
            max_uses=5,
            use_count=0,
        )
        self.db.add(invite)
        self.db.commit()

        joiner = models.User(username="joiner", email="joiner@test.com", password_hash="h")
        self.db.add(joiner)
        self.db.commit()

        member = join_building_with_invite("code123", joiner, self.db)
        self.assertIsNotNone(member)
        self.assertEqual(member.user_id, joiner.id)
        self.assertEqual(invite.use_count, 1)

    def test_join_building_with_invite_expired_returns_none(self):
        b = create_building(BuildingCreate(type="home", name="Villa", address="A", city="C", country="C"), self.owner, self.db)
        role = self.db.query(models.Role).filter(models.Role.role_name == "familymember").first()

        expired_invite = models.Invite(
            building_id=b.id,
            invited_by=self.owner.id,
            role_id=role.id,
            invite_code="EXPIRED",
            invite_type="reusable",
            status="pending",
            expires_at=datetime.utcnow() - timedelta(days=1),
        )
        self.db.add(expired_invite)
        self.db.commit()

        joiner = models.User(username="joiner2", email="j2@test.com", password_hash="h")
        self.db.add(joiner)
        self.db.commit()

        res = join_building_with_invite("EXPIRED", joiner, self.db)
        self.assertIsNone(res)
        self.assertEqual(expired_invite.status, "expired")


if __name__ == "__main__":
    unittest.main()
