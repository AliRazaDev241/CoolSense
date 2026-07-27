"""Unit tests for services/auth.py"""
import unittest
from testing.helpers import get_test_db_session
from services.auth import (
    get_user_by_email,
    get_user_by_username,
    create_user,
    authenticate_user,
    get_active_building_id,
    resolve_user_context,
)
from schema import UserRegister
import models


class TestAuthService(unittest.TestCase):
    def setUp(self):
        self.db = get_test_db_session()

    def tearDown(self):
        self.db.close()

    def test_create_and_get_user(self):
        reg = UserRegister(
            username="testuser",
            email="test@example.com",
            password="Password123!",
            confirm_password="Password123!",
        )
        user = create_user(reg, self.db)
        self.assertIsNotNone(user.id)

        by_email = get_user_by_email("test@example.com", self.db)
        self.assertIsNotNone(by_email)
        self.assertEqual(by_email.id, user.id)

        by_username = get_user_by_username("testuser", self.db)
        self.assertIsNotNone(by_username)
        self.assertEqual(by_username.id, user.id)

    def test_authenticate_user_success_and_failure(self):
        reg = UserRegister(
            username="authuser",
            email="auth@example.com",
            password="Password123!",
            confirm_password="Password123!",
        )
        create_user(reg, self.db)

        authed = authenticate_user("auth@example.com", "Password123!", self.db)
        self.assertIsNotNone(authed)

        wrong_pw = authenticate_user("auth@example.com", "WrongPassword123!", self.db)
        self.assertIsNone(wrong_pw)

        wrong_email = authenticate_user("nonexistent@example.com", "Password123!", self.db)
        self.assertIsNone(wrong_email)

    def test_get_active_building_id_and_resolve_user_context(self):
        reg = UserRegister(
            username="memberuser",
            email="member@example.com",
            password="Password123!",
            confirm_password="Password123!",
        )
        user = create_user(reg, self.db)


        # Before building membership
        self.assertIsNone(get_active_building_id(user.id, self.db))
        ctx = resolve_user_context(user, self.db)
        self.assertIsNone(ctx["building_id"])
        self.assertIsNone(ctx["role_name"])

        # Create building & member row
        b = models.Building(owner_user_id=user.id, type="home", name="Home", address="A", city="C", country="C")
        self.db.add(b)
        self.db.flush()

        role = self.db.query(models.Role).filter(models.Role.role_name == "homeowner").first()
        m = models.Member(building_id=b.id, user_id=user.id, role_id=role.id, is_active=True)
        self.db.add(m)
        self.db.commit()

        self.assertEqual(get_active_building_id(user.id, self.db), b.id)
        res_ctx = resolve_user_context(user, self.db)
        self.assertEqual(res_ctx["building_id"], b.id)
        self.assertEqual(res_ctx["role_name"], "homeowner")

    def test_resolve_user_context_global_role(self):
        tech_role = self.db.query(models.Role).filter(models.Role.role_name == "technician").first()
        user = models.User(username="tech", email="tech@example.com", password_hash="h", global_role_id=tech_role.id)
        self.db.add(user)
        self.db.commit()

        ctx = resolve_user_context(user, self.db)
        self.assertEqual(ctx["role_name"], "technician")
        self.assertIsNone(ctx["building_id"])


if __name__ == "__main__":
    unittest.main()
