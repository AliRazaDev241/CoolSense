"""Unit tests for services/group.py"""
import unittest
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.group import create_group, list_groups_by_building, delete_group
from schema import GroupCreate
import models


class TestGroupService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()
        self.user = models.User(username="g_owner", email="g_owner@test.com", password_hash="h")
        self.db.add(self.user)
        self.db.flush()

        self.building = models.Building(owner_user_id=self.user.id, type="home", name="B", address="A", city="C", country="C")
        self.db.add(self.building)
        self.db.flush()

        self.floor = models.Floor(building_id=self.building.id, floor_name="F1")
        self.db.add(self.floor)
        self.db.flush()

        self.ac1 = models.AC(owner_user_id=self.user.id, floor_id=self.floor.id, device_name="AC1", brand="B")
        self.ac2 = models.AC(owner_user_id=self.user.id, floor_id=self.floor.id, device_name="AC2", brand="B")
        self.db.add_all([self.ac1, self.ac2])
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_create_group_success(self):
        g_data = GroupCreate(building_id=self.building.id, group_name="Cooling Zone", ac_ids=[self.ac1.id, self.ac2.id])
        group = create_group(g_data, self.db)
        self.assertIsNotNone(group.id)
        self.assertEqual(group.group_name, "Cooling Zone")

    def test_create_group_invalid_ac_raises_400(self):
        g_data = GroupCreate(building_id=self.building.id, group_name="Invalid Zone", ac_ids=[99999])
        with self.assertRaises(HTTPException) as ctx:
            create_group(g_data, self.db)
        self.assertEqual(ctx.exception.status_code, 400)

    def test_list_groups_by_building(self):
        g_data = GroupCreate(building_id=self.building.id, group_name="Zone A", ac_ids=[self.ac1.id])
        create_group(g_data, self.db)

        groups = list_groups_by_building(self.building.id, self.db)
        self.assertEqual(len(groups), 1)
        self.assertEqual(groups[0]["group_name"], "Zone A")
        self.assertEqual(groups[0]["ac_ids"], [self.ac1.id])

    def test_delete_group_success_and_not_found(self):
        g_data = GroupCreate(building_id=self.building.id, group_name="Zone Del", ac_ids=[self.ac1.id])
        g = create_group(g_data, self.db)

        deleted = delete_group(g.id, self.db)
        self.assertEqual(deleted.id, g.id)

        with self.assertRaises(HTTPException) as ctx:
            delete_group(99999, self.db)
        self.assertEqual(ctx.exception.status_code, 404)


if __name__ == "__main__":
    unittest.main()
