"""Unit tests for services/ac.py"""
import unittest
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.ac import create_ac, list_ac_by_floor, delete_ac, update_ac
from schema import ACCreate, ACUpdate
import models


class TestACService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

        # Seed owner user
        self.user = models.User(
            username="ac_owner",
            email="ac_owner@example.com",
            password_hash="hashed_pw",
        )
        self.db.add(self.user)
        self.db.flush()

        # Seed building & floor
        self.building = models.Building(
            owner_user_id=self.user.id,
            type="home",
            name="Test Building",
            address="123 Street",
            city="City",
            country="Country",
        )
        self.db.add(self.building)
        self.db.flush()

        self.floor = models.Floor(
            building_id=self.building.id,
            floor_name="First Floor",
        )
        self.db.add(self.floor)
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_create_ac_success(self):
        ac_data = ACCreate(
            floor_id=self.floor.id,
            device_name="Living Room AC",
            brand="Daikin",
            model="DX-100",
        )
        ac = create_ac(ac_data, self.user, self.db)
        self.assertIsNotNone(ac.id)
        self.assertEqual(ac.device_name, "Living Room AC")
        self.assertFalse(ac.is_setup_complete)

    def test_create_ac_duplicate_raises_400(self):
        ac_data = ACCreate(
            floor_id=self.floor.id,
            device_name="Bedroom AC",
            brand="LG",
        )
        create_ac(ac_data, self.user, self.db)

        with self.assertRaises(HTTPException) as ctx:
            create_ac(ac_data, self.user, self.db)
        self.assertEqual(ctx.exception.status_code, 400)
        self.assertIn("already exists", ctx.exception.detail)

    def test_list_ac_by_floor_without_and_with_search(self):
        ac1 = ACCreate(floor_id=self.floor.id, device_name="Master AC", brand="LG")
        ac2 = ACCreate(floor_id=self.floor.id, device_name="Guest AC", brand="LG")
        create_ac(ac1, self.user, self.db)
        create_ac(ac2, self.user, self.db)

        all_acs = list_ac_by_floor(self.floor.id, self.db)
        self.assertEqual(len(all_acs), 2)

        filtered = list_ac_by_floor(self.floor.id, self.db, search="Master")
        self.assertEqual(len(filtered), 1)
        self.assertEqual(filtered[0].device_name, "Master AC")

    def test_delete_ac_success_and_not_found(self):
        ac_data = ACCreate(floor_id=self.floor.id, device_name="Temp AC", brand="Samsung")
        ac = create_ac(ac_data, self.user, self.db)

        delete_ac(ac.id, self.db)
        acs = list_ac_by_floor(self.floor.id, self.db)
        self.assertEqual(len(acs), 0)

        with self.assertRaises(HTTPException) as ctx:
            delete_ac(99999, self.db)
        self.assertEqual(ctx.exception.status_code, 404)

    def test_update_ac_success(self):
        ac_data = ACCreate(floor_id=self.floor.id, device_name="Old Name", brand="Gree")
        ac = create_ac(ac_data, self.user, self.db)

        update_data = ACUpdate(device_name="New Name", brand="Panasonic")
        updated = update_ac(ac.id, update_data, self.db)
        self.assertEqual(updated.device_name, "New Name")
        self.assertEqual(updated.brand, "Panasonic")

    def test_update_ac_duplicate_name_raises_400(self):
        ac1 = create_ac(ACCreate(floor_id=self.floor.id, device_name="AC 1", brand="Gree"), self.user, self.db)
        ac2 = create_ac(ACCreate(floor_id=self.floor.id, device_name="AC 2", brand="Gree"), self.user, self.db)

        update_data = ACUpdate(device_name="AC 1")
        with self.assertRaises(HTTPException) as ctx:
            update_ac(ac2.id, update_data, self.db)
        self.assertEqual(ctx.exception.status_code, 400)


if __name__ == "__main__":
    unittest.main()
