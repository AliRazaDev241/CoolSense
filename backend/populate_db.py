"""Populate db with realistic data across every table: users for every role,
buildings, memberships, floors, ACs, settings, sensor readings, groups, and
invites. Run this after seed.py (which only creates Role rows).
"""

from core.db import SESSION_LOCAL
from core.auth import get_password_hash
from core.logger import get_logger
import models

logger = get_logger("app")

# role_name must match seed.py's ROLE_NAMES / core/rbac.py's ROLE_TIER keys exactly
USERS = [
    # (username, email, password, role_name, building_key)
    ("admin1", "admin1@coolsense.io", "AdminPass123!", "admin", None),
    ("tech1", "tech1@coolsense.io", "TechPass123!", "technician", "office"),
    ("officemgr1", "officemgr1@coolsense.io", "MgrPass123!", "officemanager", "office"),
    ("homeowner1", "homeowner1@coolsense.io", "OwnerPass123!", "homeowner", "home"),
    ("employee1", "employee1@coolsense.io", "EmpPass123!", "employee", "office"),
    ("employee2", "employee2@coolsense.io", "EmpPass123!", "employee", "office"),
    ("family1", "family1@coolsense.io", "FamPass123!", "familymember", "home"),
    ("family2", "family2@coolsense.io", "FamPass123!", "familymember", "home"),
]


def populate_db():
    db = SESSION_LOCAL()

    try:
        logger.info("Starting full db population...")

        # --- Users + Members ---
        created_users = {}
        for username, email, password, role_name, building_key in USERS:
            existing = db.query(models.User).filter(models.User.username == username).first()
            if existing:
                created_users[username] = existing
                continue

            user = models.User(
                username=username,
                email=email,
                password_hash=get_password_hash(password),
                onboarding_completed=True,
            )
            db.add(user)
            db.flush()
            created_users[username] = user

        # --- Buildings (owner set after users exist) ---
        office = db.query(models.Building).filter(models.Building.name == "Acme Office").first()
        if not office:
            office = models.Building(
                owner_user_id=created_users["officemgr1"].id,
                type="office",
                name="Acme Office",
                address="123 Business Ave",
                city="Karachi",
                country="Pakistan",
            )
            db.add(office)
            db.flush()

        home = db.query(models.Building).filter(models.Building.name == "The Khan Residence").first()
        if not home:
            home = models.Building(
                owner_user_id=created_users["homeowner1"].id,
                type="home",
                name="The Khan Residence",
                address="456 Garden Road",
                city="Karachi",
                country="Pakistan",
            )
            db.add(home)
            db.flush()

        buildings = {"office": office, "home": home}
        role_cache = {r.role_name: r for r in db.query(models.Role).all()}

        for username, _, _, role_name, building_key in USERS:
            if not role_name or not building_key:
                continue  # admin has no building membership
            building = buildings[building_key]
            user = created_users[username]
            exists = (
                db.query(models.Member)
                .filter(models.Member.building_id == building.id, models.Member.user_id == user.id)
                .first()
            )
            if exists:
                continue
            role = role_cache.get(role_name)
            if not role:
                raise RuntimeError(f"Role '{role_name}' not found — run seed.py first")
            db.add(models.Member(
                building_id=building.id,
                user_id=user.id,
                role_id=role.id,
                is_active=True,
            ))
        db.flush()

        # --- Floors ---
        def get_or_create_floor(building, floor_no):
            floor = (
                db.query(models.Floor)
                .filter(models.Floor.building_id == building.id, models.Floor.floor_no == floor_no)
                .first()
            )
            if floor:
                return floor
            floor = models.Floor(building_id=building.id, floor_no=floor_no)
            db.add(floor)
            db.flush()
            return floor

        office_floor_1 = get_or_create_floor(office, 1)
        office_floor_2 = get_or_create_floor(office, 2)
        home_floor_1 = get_or_create_floor(home, 1)

        # --- ACs ---
        def get_or_create_ac(owner_id, floor, device_name, brand, model):
            ac = db.query(models.AC).filter(
                models.AC.floor_id == floor.id, models.AC.device_name == device_name
            ).first()
            if ac:
                return ac
            ac = models.AC(
                owner_user_id=owner_id,
                floor_id=floor.id,
                device_name=device_name,
                brand=brand,
                model=model,
                is_setup_complete=True,
            )
            db.add(ac)
            db.flush()
            return ac

        officemgr_id = created_users["officemgr1"].id
        homeowner_id = created_users["homeowner1"].id

        ac_conf_room = get_or_create_ac(officemgr_id, office_floor_1, "Conference Room AC", "Daikin", "FTKF50")
        ac_open_office = get_or_create_ac(officemgr_id, office_floor_2, "Open Office AC", "Mitsubishi", "MSZ-GL")
        ac_reception = get_or_create_ac(officemgr_id, office_floor_1, "Reception AC", "LG", "S4-Q12")
        ac_living_room = get_or_create_ac(homeowner_id, home_floor_1, "Living Room AC", "Gree", "GS-12")
        ac_bedroom = get_or_create_ac(homeowner_id, home_floor_1, "Bedroom AC", "Haier", "HSU-18")

        # --- ACSettings (one-to-one per AC) ---
        def get_or_create_settings(ac, **kwargs):
            settings = db.query(models.ACSettings).filter(models.ACSettings.ac_id == ac.id).first()
            if settings:
                return settings
            settings = models.ACSettings(ac_id=ac.id, **kwargs)
            db.add(settings)
            return settings

        get_or_create_settings(ac_conf_room, is_power_on=True, temperature=22.5, fan_speed="medium", mode="cool")
        get_or_create_settings(ac_open_office, is_power_on=False, temperature=25.0, fan_speed="auto", mode="cool")
        get_or_create_settings(ac_reception, is_power_on=True, temperature=23.0, fan_speed="low", mode="cool")
        get_or_create_settings(ac_living_room, is_power_on=True, temperature=24.0, fan_speed="low", mode="cool")
        get_or_create_settings(ac_bedroom, is_power_on=False, temperature=26.0, fan_speed="auto", mode="dry")

        # --- SensorReadings ---
        db.add_all([
            models.SensorReading(ac_id=ac_conf_room.id, surrounding_temperature=23.1, outside_temperature=34.0,
                                  room_humidity=55.0, power_usage=1.2, current_consumption=5.4,
                                  voltage=220.0, hardware_power_on=True),
            models.SensorReading(ac_id=ac_open_office.id, surrounding_temperature=26.4, outside_temperature=34.0,
                                  room_humidity=58.0, power_usage=0.0, current_consumption=0.0,
                                  voltage=219.8, hardware_power_on=False),
            models.SensorReading(ac_id=ac_living_room.id, surrounding_temperature=24.8, outside_temperature=36.2,
                                  room_humidity=60.0, power_usage=0.9, current_consumption=4.1,
                                  voltage=219.5, hardware_power_on=True),
        ])

        # --- Groups + GroupMembers ---
        def get_or_create_group(building, group_name):
            group = db.query(models.Group).filter(
                models.Group.building_id == building.id, models.Group.group_name == group_name
            ).first()
            if group:
                return group
            group = models.Group(building_id=building.id, group_name=group_name)
            db.add(group)
            db.flush()
            return group

        office_group = get_or_create_group(office, "All Office ACs")
        for ac in (ac_conf_room, ac_open_office, ac_reception):
            exists = db.query(models.GroupMember).filter(
                models.GroupMember.group_id == office_group.id, models.GroupMember.ac_id == ac.id
            ).first()
            if not exists:
                db.add(models.GroupMember(group_id=office_group.id, ac_id=ac.id))

        # --- Invites (for testing /building/join) ---
        def get_or_create_invite(building, invited_by, role_name, code, **kwargs):
            invite = db.query(models.Invite).filter(models.Invite.invite_code == code).first()
            if invite:
                return invite
            role = role_cache[role_name]
            invite = models.Invite(
                building_id=building.id,
                invited_by=invited_by,
                role_id=role.id,
                invite_code=code,
                **kwargs,
            )
            db.add(invite)
            return invite

        get_or_create_invite(
            office, officemgr_id, "employee", "OFFICEJOIN1",
            invite_type="reusable", status="pending", max_uses=10, use_count=0,
        )
        get_or_create_invite(
            home, homeowner_id, "familymember", "HOMEJOIN1",
            invite_type="reusable", status="pending", max_uses=5, use_count=0,
        )

        db.commit()
        logger.info("Database population complete.")

        for username, email, password, role_name, building_key in USERS:
            logger.info(
                "Seeded login: username=%s email=%s password=%s role=%s building=%s",
                username, email, password, role_name, building_key,
            )

        print("=" * 70)
        print(f"office.id={office.id}  home.id={home.id}")
        print(f"Floors: office_floor_1={office_floor_1.id} office_floor_2={office_floor_2.id} home_floor_1={home_floor_1.id}")
        print(f"ACs: conf_room={ac_conf_room.id} open_office={ac_open_office.id} reception={ac_reception.id} "
              f"living_room={ac_living_room.id} bedroom={ac_bedroom.id}")
        print(f"office_group.id={office_group.id}")
        print("Invite codes: OFFICEJOIN1 (office/employee), HOMEJOIN1 (home/familymember)")
        print("=" * 70)
        print("\nLogin credentials (POST /auth/login with email + password):\n")
        for username, email, password, role_name, building_key in USERS:
            print(f"{username:15s} email={email:28s} password={password:15s} role={str(role_name):15s} building={str(building_key)}")
        print()

    except Exception as e:
        db.rollback()
        logger.error("Database population failed: %s", e)
        raise

    finally:
        db.close()
        logger.debug("Database session closed")


if __name__ == "__main__":
    populate_db()