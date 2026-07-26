"""Unit tests for services/floor.py"""
import unittest
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.floor import (
    list_floors_by_building,
    get_floor_metrics,
    create_floor,
    delete_floor,
)
from schema import FloorCreate
import models


class TestFloorService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()
        self.user = models.User(username="f_owner", email="f_owner@test.com", password_hash="h")
        self.db.add(self.user)
        self.db.flush()

        self.building = models.Building(owner_user_id=self.user.id, type="home", name="B", address="A", city="C", country="C")
        self.db.add(self.building)
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_create_floor_success_and_duplicate(self):
        f_data = FloorCreate(building_id=self.building.id, floor_name="Ground Floor")
        floor = create_floor(f_data, self.db)
        self.assertIsNotNone(floor.id)
        self.assertEqual(floor.floor_name, "Ground Floor")

        with self.assertRaises(HTTPException) as ctx:
            create_floor(f_data, self.db)
        self.assertEqual(ctx.exception.status_code, 400)

    def test_list_floors_by_building(self):
        create_floor(FloorCreate(building_id=self.building.id, floor_name="F1"), self.db)
        create_floor(FloorCreate(building_id=self.building.id, floor_name="F2"), self.db)

        floors = list_floors_by_building(self.building.id, self.db)
        self.assertEqual(len(floors), 2)

        search_res = list_floors_by_building(self.building.id, self.db, search="F1")
        self.assertEqual(len(search_res), 1)

    def test_get_floor_metrics(self):
        floor = create_floor(FloorCreate(building_id=self.building.id, floor_name="F1"), self.db)
        ac = models.AC(owner_user_id=self.user.id, floor_id=floor.id, device_name="AC", brand="B")
        self.db.add(ac)
        self.db.flush()

        s = models.ACSettings(ac_id=ac.id, is_power_on=True, temperature=21.0)
        self.db.add(s)
        self.db.commit()

        metrics = get_floor_metrics(floor.id, self.db)
        self.assertEqual(metrics["total_acs"], 1)
        self.assertEqual(metrics["active_acs"], 1)
        self.assertEqual(metrics["idle_acs"], 0)
        self.assertEqual(metrics["avg_temperature"], 21.0)

    def test_delete_floor(self):
        floor = create_floor(FloorCreate(building_id=self.building.id, floor_name="DelFloor"), self.db)
        delete_floor(floor.id, self.db)

        floors = list_floors_by_building(self.building.id, self.db)
        self.assertEqual(len(floors), 0)

        with self.assertRaises(HTTPException) as ctx:
            delete_floor(99999, self.db)
        self.assertEqual(ctx.exception.status_code, 404)


if __name__ == "__main__":
    unittest.main()
