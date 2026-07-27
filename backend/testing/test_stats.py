"""Unit tests for services/stats.py"""
import unittest
from datetime import datetime, timedelta
from testing.helpers import get_test_db_session
from services.stats import (
    get_available_filters,
    get_summary,
    get_trend,
    get_by_floor,
    get_by_hour,
    get_comparison,
)
import models


class TestStatsService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

        self.user = models.User(username="st_owner", email="st_owner@test.com", password_hash="h")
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

    def test_get_available_filters_empty_building(self):
        empty_b = models.Building(owner_user_id=self.user.id, type="home", name="Empty", address="A", city="C", country="C")
        self.db.add(empty_b)
        self.db.commit()

        filters = get_available_filters(empty_b.id, self.db)
        self.assertEqual(filters, [])

    def test_get_available_filters_with_readings(self):
        now = datetime.utcnow()
        # Reading from 10 days ago
        r = models.SensorReading(device_id=self.ac.id, power_usage=50.0, timestamp=now - timedelta(days=10))
        self.db.add(r)
        self.db.commit()

        filters = get_available_filters(self.building.id, self.db)
        self.assertIn("1D", filters)
        self.assertIn("7D", filters)
        self.assertNotIn("30D", filters)

    def test_get_summary(self):
        now = datetime.utcnow()
        r = models.SensorReading(device_id=self.ac.id, power_usage=12.5, timestamp=now - timedelta(hours=2))
        self.db.add(r)
        self.db.commit()

        summary = get_summary(self.building.id, "1D", self.db)
        self.assertIn("total_power_usage", summary)
        self.assertIn("active_ac_count", summary)
        self.assertIn("total_ac_count", summary)
        self.assertEqual(summary["total_ac_count"], 1)

    def test_get_trend(self):
        points = get_trend(self.building.id, "1D", self.db)
        self.assertEqual(len(points), 24)
        for p in points:
            self.assertIn("label", p)
            self.assertIn("value", p)

    def test_get_by_floor(self):
        res = get_by_floor(self.building.id, "1D", self.db)
        self.assertIsInstance(res, dict)

    def test_get_by_hour(self):
        hours = get_by_hour(self.building.id, "1D", self.db)
        self.assertEqual(len(hours), 24)

    def test_get_comparison(self):
        comp = get_comparison(self.building.id, "1D", self.db)
        self.assertEqual(len(comp), 4)  # Morning, Afternoon, Evening, Night
        for item in comp:
            self.assertIn("label", item)
            self.assertIn("current", item)
            self.assertIn("previous", item)


if __name__ == "__main__":
    unittest.main()
