"""Unit tests for services/sensor_readings.py"""
import unittest
from datetime import datetime, timedelta
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.sensor_readings import get_latest_reading, get_sensor_readings_aggregate
import models


class TestSensorReadingsService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

        self.device1 = models.Device(secret_key="dev1", status="claimed")
        self.device2 = models.Device(secret_key="dev2", status="claimed")
        self.db.add_all([self.device1, self.device2])
        self.db.commit()

    def tearDown(self):
        self.db.close()

    def test_get_latest_reading_success_and_not_found(self):
        now = datetime.utcnow()
        r1 = models.SensorReading(device_id=self.device1.id, surrounding_temperature=24.5, timestamp=now - timedelta(minutes=10))
        r2 = models.SensorReading(device_id=self.device1.id, surrounding_temperature=22.0, timestamp=now)
        self.db.add_all([r1, r2])
        self.db.commit()

        latest = get_latest_reading(self.device1.id, self.db)
        self.assertEqual(float(latest.surrounding_temperature), 22.0)

        with self.assertRaises(HTTPException) as ctx:
            get_latest_reading(99999, self.db)
        self.assertEqual(ctx.exception.status_code, 404)

    def test_get_sensor_readings_aggregate_success(self):
        now = datetime.utcnow()
        r1 = models.SensorReading(
            device_id=self.device1.id,
            surrounding_temperature=24.0,
            room_humidity=50.0,
            power_usage=100.0,
            hardware_power_on=True,
            timestamp=now,
        )
        r2 = models.SensorReading(
            device_id=self.device2.id,
            surrounding_temperature=26.0,
            room_humidity=60.0,
            power_usage=200.0,
            hardware_power_on=True,
            timestamp=now - timedelta(minutes=1),
        )
        self.db.add_all([r1, r2])
        self.db.commit()

        agg = get_sensor_readings_aggregate([self.device1.id, self.device2.id], self.db)
        self.assertEqual(agg["surrounding_temperature"], 25.0)
        self.assertEqual(agg["room_humidity"], 55.0)
        self.assertEqual(agg["power_usage"], 300.0)
        self.assertEqual(agg["ac_count"], 2)

    def test_get_sensor_readings_aggregate_no_readings_raises_404(self):
        with self.assertRaises(HTTPException) as ctx:
            get_sensor_readings_aggregate([99999], self.db)
        self.assertEqual(ctx.exception.status_code, 404)


if __name__ == "__main__":
    unittest.main()
