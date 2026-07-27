"""Unit tests for services/ac_settings.py"""
import unittest
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.ac_settings import (
    upsert_ac_settings_bulk,
    get_ac_settings_aggregate,
    get_ac_settings_single,
)
from schema import ACSettingsBulkUpdate
import models


class TestACSettingsService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

        # Seed owner & building & floor & AC
        self.user = models.User(username="owner", email="owner@test.com", password_hash="h")
        self.db.add(self.user)
        self.db.flush()

        self.building = models.Building(
            owner_user_id=self.user.id, type="home", name="B1", address="A", city="C", country="C"
        )
        self.db.add(self.building)
        self.db.flush()

        self.floor = models.Floor(building_id=self.building.id, floor_name="F1")
        self.db.add(self.floor)
        self.db.flush()

        self.ac1 = models.AC(owner_user_id=self.user.id, floor_id=self.floor.id, device_name="AC 1", brand="B")
        self.ac2 = models.AC(owner_user_id=self.user.id, floor_id=self.floor.id, device_name="AC 2", brand="B")
        self.db.add_all([self.ac1, self.ac2])
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_upsert_ac_settings_bulk_creates_and_updates(self):
        update = ACSettingsBulkUpdate(
            ac_ids=[self.ac1.id, self.ac2.id],
            temperature=22.5,
            fan_speed="high",
            mode="cool",
        )
        results = upsert_ac_settings_bulk(update, self.db)
        self.assertEqual(len(results), 2)
        self.assertEqual(float(results[0].temperature), 22.5)
        self.assertEqual(results[0].fan_speed, "high")

    def test_upsert_ac_settings_empty_ids_raises_404(self):
        update = ACSettingsBulkUpdate(ac_ids=[], temperature=20.0)
        with self.assertRaises(HTTPException) as ctx:
            upsert_ac_settings_bulk(update, self.db)
        self.assertEqual(ctx.exception.status_code, 404)

    def test_get_ac_settings_single_success_and_not_found(self):
        # Create row first
        update = ACSettingsBulkUpdate(ac_ids=[self.ac1.id], temperature=25.0)
        upsert_ac_settings_bulk(update, self.db)

        settings = get_ac_settings_single(self.ac1.id, self.db)
        self.assertEqual(settings.ac_id, self.ac1.id)

        with self.assertRaises(HTTPException) as ctx:
            get_ac_settings_single(99999, self.db)
        self.assertEqual(ctx.exception.status_code, 404)

    def test_get_ac_settings_aggregate_success_and_mixed(self):
        # ac1: power on, temp 22.0
        # ac2: power off, temp 24.0
        s1 = models.ACSettings(ac_id=self.ac1.id, is_power_on=True, temperature=22.0)
        s2 = models.ACSettings(ac_id=self.ac2.id, is_power_on=False, temperature=24.0)
        self.db.add_all([s1, s2])
        self.db.commit()

        agg = get_ac_settings_aggregate([self.ac1.id, self.ac2.id], self.db)
        self.assertTrue(agg["is_power_on"]["is_mixed"])
        self.assertEqual(agg["temperature_anchor"], 23.0)

    def test_get_ac_settings_aggregate_missing_row_raises_404(self):
        with self.assertRaises(HTTPException) as ctx:
            get_ac_settings_aggregate([self.ac1.id], self.db)
        self.assertEqual(ctx.exception.status_code, 404)


if __name__ == "__main__":
    unittest.main()
