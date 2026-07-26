"""Unit tests for services/analytics.py"""
import unittest
from datetime import datetime, date, timedelta
from testing.helpers import get_test_db_session
from services.analytics import (
    _get_period_energy_by_device,
    get_device_analytics,
    get_daily_consumption_totals,
    get_weekly_energy_breakdown,
    get_user_growth,
)
import models


class TestAnalyticsService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

        # Seed device
        self.device = models.Device(secret_key="secret123", status="claimed", is_online=True)
        self.db.add(self.device)
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_get_period_energy_by_device(self):
        now = datetime.utcnow()
        start = now - timedelta(hours=2)
        end = now + timedelta(hours=2)

        r1 = models.SensorReading(device_id=self.device.id, energy_usage=10.0, timestamp=start + timedelta(minutes=10))
        r2 = models.SensorReading(device_id=self.device.id, energy_usage=25.5, timestamp=start + timedelta(minutes=50))
        self.db.add_all([r1, r2])
        self.db.commit()

        energy = _get_period_energy_by_device(self.db, start, end)
        self.assertEqual(energy, 15.5)

    def test_get_device_analytics(self):
        result = get_device_analytics(self.db)
        self.assertIn("total_devices", result)
        self.assertIn("online_devices", result)
        self.assertIn("today_energy_usage", result)
        self.assertEqual(result["total_devices"], 1)
        self.assertEqual(result["online_devices"], 1)

    def test_get_daily_consumption_totals(self):
        totals = get_daily_consumption_totals(self.db, days=3)
        self.assertEqual(len(totals), 3)
        for item in totals:
            self.assertIn("date", item)
            self.assertIn("consumption", item)

    def test_get_weekly_energy_breakdown(self):
        breakdown = get_weekly_energy_breakdown(self.db)
        self.assertIn("daily_breakdown", breakdown)
        self.assertIn("average_daily_consumption", breakdown)
        self.assertIn("peak_usage_day", breakdown)
        self.assertIn("lowest_usage_day", breakdown)

    def test_get_user_growth(self):
        u1 = models.User(username="u1", email="u1@test.com", password_hash="h", created_at=datetime.utcnow())
        self.db.add(u1)
        self.db.commit()

        growth = get_user_growth(self.db, months=3)
        self.assertIn("points", growth)
        self.assertIn("growth_percentage", growth)
        self.assertEqual(len(growth["points"]), 3)


if __name__ == "__main__":
    unittest.main()
