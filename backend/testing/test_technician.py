"""Unit tests for services/technician.py"""
import unittest
from fastapi import HTTPException
from testing.helpers import get_test_db_session
from services.technician import (
    list_technicians,
    create_technician,
    update_technician,
    delete_technician,
)
from schema import TechnicianCreate, TechnicianUpdate
import models


class TestTechnicianService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

    def tearDown(self):
        self.db.close()

    def test_create_technician_success_and_duplicates(self):
        tech_data = TechnicianCreate(
            username="tech1",
            email="tech1@example.com",
            password="Password123!",
            confirm_password="Password123!",
        )
        tech = create_technician(tech_data, self.db)
        self.assertIsNotNone(tech.id)
        self.assertEqual(tech.username, "tech1")
        self.assertTrue(tech.onboarding_completed)

        # Duplicate email
        dup_email = TechnicianCreate(
            username="tech2",
            email="tech1@example.com",
            password="Password123!",
            confirm_password="Password123!",
        )
        with self.assertRaises(HTTPException) as ctx:
            create_technician(dup_email, self.db)
        self.assertEqual(ctx.exception.status_code, 400)

        # Duplicate username
        dup_user = TechnicianCreate(
            username="tech1",
            email="tech2@example.com",
            password="Password123!",
            confirm_password="Password123!",
        )
        with self.assertRaises(HTTPException) as ctx:
            create_technician(dup_user, self.db)
        self.assertEqual(ctx.exception.status_code, 400)

    def test_list_technicians(self):
        t1 = TechnicianCreate(username="techA", email="a@test.com", password="Password123!", confirm_password="Password123!")
        t2 = TechnicianCreate(username="techB", email="b@test.com", password="Password123!", confirm_password="Password123!")
        create_technician(t1, self.db)
        create_technician(t2, self.db)

        techs = list_technicians(self.db)
        self.assertEqual(len(techs), 2)

        search_res = list_technicians(self.db, search="techA")
        self.assertEqual(len(search_res), 1)
        self.assertEqual(search_res[0].username, "techA")

    def test_update_technician(self):
        t = create_technician(TechnicianCreate(username="oldtech", email="old@test.com", password="Password123!", confirm_password="Password123!"), self.db)

        up = TechnicianUpdate(username="newtech")
        updated = update_technician(t.id, up, self.db)
        self.assertEqual(updated.username, "newtech")

    def test_delete_technician(self):
        t = create_technician(TechnicianCreate(username="deltech", email="del@test.com", password="Password123!", confirm_password="Password123!"), self.db)

        delete_technician(t.id, self.db)
        techs = list_technicians(self.db)
        self.assertEqual(len(techs), 0)


        with self.assertRaises(HTTPException) as ctx:
            delete_technician(99999, self.db)
        self.assertEqual(ctx.exception.status_code, 404)


if __name__ == "__main__":
    unittest.main()
