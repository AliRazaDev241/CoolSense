"""Unit tests for services/schedule.py"""
import unittest
from datetime import time
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.schedule import (
    list_schedules_by_building,
    create_schedule,
    update_schedule,
    delete_schedule,
)
from schema import ScheduleCreate, ScheduleUpdate
import models


class TestScheduleService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()
        self.user = models.User(username="sch_owner", email="sch_owner@test.com", password_hash="h")
        self.db.add(self.user)
        self.db.flush()

        self.building = models.Building(owner_user_id=self.user.id, type="home", name="B", address="A", city="C", country="C")
        self.db.add(self.building)
        self.db.flush()

        self.floor = models.Floor(building_id=self.building.id, floor_name="F1")
        self.db.add(self.floor)
        self.db.flush()

        self.ac = models.AC(owner_user_id=self.user.id, floor_id=self.floor.id, device_name="AC1", brand="B")
        self.db.add(self.ac)
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_create_and_list_schedules(self):
        sch_data = ScheduleCreate(
            ac_ids=[self.ac.id],
            schedule_name="Night Mode",
            days_of_week=[1, 2, 3, 4, 5],
            start_time=time(8, 0),
            end_time=time(18, 0),
            is_power_on=True,
            temperature=24.0,
            fan_speed="auto",
            mode="cool",
            eco_mode=True,
        )
        res = create_schedule(sch_data, self.user, self.db)
        self.assertIsNotNone(res["schedule"].id)
        self.assertEqual(res["ac_ids"], [self.ac.id])

        schedules = list_schedules_by_building(self.building.id, self.db)
        self.assertEqual(len(schedules), 1)
        self.assertEqual(schedules[0]["schedule"].schedule_name, "Night Mode")

    def test_create_schedule_missing_ac_raises_404(self):
        sch_data = ScheduleCreate(
            ac_ids=[99999],
            schedule_name="Invalid",
            start_time=time(10, 0),
            end_time=time(12, 0),
        )
        with self.assertRaises(HTTPException) as ctx:
            create_schedule(sch_data, self.user, self.db)
        self.assertEqual(ctx.exception.status_code, 404)

    def test_update_schedule_invalid_time_raises_422(self):
        sch_data = ScheduleCreate(
            ac_ids=[self.ac.id],
            schedule_name="Valid",
            start_time=time(10, 0),
            end_time=time(12, 0),
        )
        res = create_schedule(sch_data, self.user, self.db)
        sch_id = res["schedule"].id

        update_data = ScheduleUpdate(start_time=time(14, 0), end_time=time(12, 0))
        with self.assertRaises(HTTPException) as ctx:
            update_schedule(sch_id, update_data, self.db)
        self.assertEqual(ctx.exception.status_code, 422)

    def test_delete_schedule_success_and_not_found(self):
        sch_data = ScheduleCreate(
            ac_ids=[self.ac.id],
            schedule_name="To Delete",
            start_time=time(10, 0),
            end_time=time(12, 0),
        )
        res = create_schedule(sch_data, self.user, self.db)
        sch_id = res["schedule"].id

        delete_schedule(sch_id, self.db)
        schedules = list_schedules_by_building(self.building.id, self.db)
        self.assertEqual(len(schedules), 0)

        with self.assertRaises(HTTPException) as ctx:
            delete_schedule(99999, self.db)
        self.assertEqual(ctx.exception.status_code, 404)


if __name__ == "__main__":
    unittest.main()
