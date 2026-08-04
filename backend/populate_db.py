"""Populate db with realistic data across every table: users for every role,
multiple buildings per type (for cross-building RBAC testing), memberships
(including an inactive one and a multi-building user), floors, brands, ACs,
settings, 30+ days of hourly sensor readings per AC, groups, and invites
(including expired / fully-used / single-use edge cases). Run this after
seed.py (which only creates Role rows).

Requires: pip install faker --break-system-packages
"""

import math
import random
import secrets
from datetime import datetime, timedelta

from faker import Faker

from core.db import SESSION_LOCAL
from core.auth import get_password_hash
from core.logger import get_logger
import models

logger = get_logger("app")

random.seed(42)
fake = Faker()
Faker.seed(42)

# role_name must match seed.py's ROLE_NAMES / core/rbac.py's ROLE_TIER keys exactly
# (username, email, password, role_name, building_key)
USERS = [
    ("admin1", "admin1@coolsense.io", "AdminPass123!", "admin", None),
    ("tech1", "tech1@coolsense.io", "TechPass123!", "technician", "office1"),
    ("officemgr1", "officemgr1@coolsense.io", "MgrPass123!", "officemanager", "office1"),
    ("officemgr2", "officemgr2@coolsense.io", "MgrPass456!", "officemanager", "office2"),
    ("homeowner1", "homeowner1@coolsense.io", "OwnerPass123!", "homeowner", "home1"),
    ("homeowner2", "homeowner2@coolsense.io", "OwnerPass456!", "homeowner", "home2"),
    ("employee1", "employee1@coolsense.io", "EmpPass123!", "employee", "office1"),
    ("employee2", "employee2@coolsense.io", "EmpPass123!", "employee", "office1"),
    ("employee3", "employee3@coolsense.io", "EmpPass789!", "employee", "office2"),
    ("inactive_emp", "inactive_emp@coolsense.io", "GonePass123!", "employee", "office1"),
    ("family1", "family1@coolsense.io", "FamPass123!", "familymember", "home1"),
    ("family2", "family2@coolsense.io", "FamPass123!", "familymember", "home1"),
    ("family3", "family3@coolsense.io", "FamPass789!", "familymember", "home2"),
    ("multi1", "multi1@coolsense.io", "MultiPass123!", "employee", "office2"),
]

# users who are a MEMBER in more than one building — (username, building_key, role_name)
EXTRA_MEMBERSHIPS = [
    ("multi1", "home1", "familymember"),
]

# usernames whose primary membership row should be seeded inactive (removed member)
INACTIVE_USERNAMES = {"inactive_emp"}

# device_name of ACs that should be seeded WITHOUT a claimed device, so you can
# manually exercise POST /device/initialize + POST /device/link without real
# ESP32 hardware. Matched against device_name within get_or_create_ac calls below.
UNPAIRED_AC_NAMES = {"Meeting Room AC", "Kids Room AC"}

# Sample brand rows for the /brands dropdown — AC.brand is now a brand_id FK
# (models.Brand), not a free-text string, so these have to exist before any
# AC row can reference one.
BRAND_NAMES = ["Walls", "Hico", "Baskin Robbins", "Omore", "Yummy"]


def populate_db():
    db = SESSION_LOCAL()

    try:
        logger.info("Starting full db population...")

        # --- Users ---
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

        # --- Brands ---
        def get_or_create_brand(brand_name):
            brand = db.query(models.Brand).filter(models.Brand.brand_name == brand_name).first()
            if brand:
                return brand
            brand = models.Brand(brand_name=brand_name)
            db.add(brand)
            db.flush()
            return brand

        brands = [get_or_create_brand(name) for name in BRAND_NAMES]
        brand_walls, brand_hico, brand_baskin, brand_omore, brand_yummy = brands

        # --- Buildings ---
        def get_or_create_building(name, type_, owner_id):
            b = db.query(models.Building).filter(models.Building.name == name).first()
            if b:
                return b
            b = models.Building(
                owner_user_id=owner_id,
                type=type_,
                name=name,
                address=fake.street_address(),
                city=random.choice(["Karachi", "Lahore", "Islamabad"]),
                country="Pakistan",
            )
            db.add(b)
            db.flush()
            return b

        office1 = get_or_create_building("Acme Office", "office", created_users["officemgr1"].id)
        office2 = get_or_create_building("Nimbus Coworking Hub", "office", created_users["officemgr2"].id)
        home1 = get_or_create_building("The Khan Residence", "home", created_users["homeowner1"].id)
        home2 = get_or_create_building("The Ahmed Family Home", "home", created_users["homeowner2"].id)

        buildings = {"office1": office1, "office2": office2, "home1": home1, "home2": home2}
        role_cache = {r.role_name: r for r in db.query(models.Role).all()}

        # --- Memberships ---
        def add_membership(username, building_key, role_name, is_active=True):
            building = buildings[building_key]
            user = created_users[username]
            exists = (
                db.query(models.Member)
                .filter(models.Member.building_id == building.id, models.Member.user_id == user.id)
                .first()
            )
            if exists:
                return
            role = role_cache.get(role_name)
            if not role:
                raise RuntimeError(f"Role '{role_name}' not found — run seed.py first")
            db.add(models.Member(
                building_id=building.id,
                user_id=user.id,
                role_id=role.id,
                is_active=is_active,
            ))

        for username, _, _, role_name, building_key in USERS:
            if not role_name or not building_key:
                continue  # admin has no building membership
            add_membership(username, building_key, role_name, is_active=username not in INACTIVE_USERNAMES)

        for username, building_key, role_name in EXTRA_MEMBERSHIPS:
            add_membership(username, building_key, role_name)

        db.flush()

        # --- Floors ---
        def get_or_create_floor(building, floor_name):
            floor = (
                db.query(models.Floor)
                .filter(models.Floor.building_id == building.id, models.Floor.floor_name == floor_name)
                .first()
            )
            if floor:
                return floor
            floor = models.Floor(building_id=building.id, floor_name=floor_name)
            db.add(floor)
            db.flush()
            return floor

        office1_floor_1 = get_or_create_floor(office1, "Ground Floor")
        office1_floor_2 = get_or_create_floor(office1, "1st Floor")
        office2_floor_1 = get_or_create_floor(office2, "Ground Floor")
        office2_floor_2 = get_or_create_floor(office2, "2nd Floor")
        home1_floor_1 = get_or_create_floor(home1, "Ground Floor")
        home2_floor_1 = get_or_create_floor(home2, "Ground Floor")
        home2_floor_2 = get_or_create_floor(home2, "Upper Floor")

        # --- ACs ---
        # brand is now a Brand row (brand_id FK), not a free-text string.
        # is_setup_complete defaults based on UNPAIRED_AC_NAMES instead of
        # always True, since a real AC isn't "set up" until a device links to it.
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
                brand_id=brand.id,
                model=model,
                is_setup_complete=device_name not in UNPAIRED_AC_NAMES,
            )
            db.add(ac)
            db.flush()
            return ac

        officemgr1_id = created_users["officemgr1"].id
        officemgr2_id = created_users["officemgr2"].id
        homeowner1_id = created_users["homeowner1"].id
        homeowner2_id = created_users["homeowner2"].id

        ac_conf_room = get_or_create_ac(officemgr1_id, office1_floor_1, "Conference Room AC", brand_walls, "FTKF50")
        ac_open_office = get_or_create_ac(officemgr1_id, office1_floor_2, "Open Office AC", brand_hico, "MSZ-GL")
        ac_reception = get_or_create_ac(officemgr1_id, office1_floor_1, "Reception AC", brand_baskin, "S4-Q12")
        ac_lobby2 = get_or_create_ac(officemgr2_id, office2_floor_1, "Lobby AC", brand_omore, "FTKM60")
        ac_meeting2 = get_or_create_ac(officemgr2_id, office2_floor_2, "Meeting Room AC", brand_yummy, "GS-18")
        ac_living_room = get_or_create_ac(homeowner1_id, home1_floor_1, "Living Room AC", brand_walls, "GS-12")
        ac_bedroom = get_or_create_ac(homeowner1_id, home1_floor_1, "Bedroom AC", brand_hico, "HSU-18")
        ac_living_room2 = get_or_create_ac(homeowner2_id, home2_floor_1, "Living Room AC", brand_baskin, "HSU-12")
        ac_kids_room = get_or_create_ac(homeowner2_id, home2_floor_2, "Kids Room AC", brand_omore, "S3-Q9")

        # ACs that already have (or will have) a claimed device — everything except UNPAIRED_AC_NAMES
        acs_to_pair = [
            ac_conf_room, ac_open_office, ac_reception,
            ac_lobby2,
            ac_living_room, ac_bedroom,
            ac_living_room2,
        ]
        # ACs deliberately left unset-up, for manual /device/initialize + /device/link testing
        acs_pending_setup = [ac_meeting2, ac_kids_room]

        all_acs = acs_to_pair + acs_pending_setup

        # --- Devices: claimed, one per already-paired AC ---
        def get_or_create_claimed_device(ac):
            device = db.query(models.Device).filter(models.Device.ac_id == ac.id).first()
            if device:
                return device
            device = models.Device(
                secret_key=secrets.token_hex(32),
                invite_code=None,  # claimed devices don't retain an invite_code
                ac_id=ac.id,
                status="claimed",
                is_online=random.choice([True, False]),
                last_seen_at=datetime.utcnow() - timedelta(minutes=random.randint(0, 60)),
            )
            db.add(device)
            db.flush()
            return device

        claimed_devices = [get_or_create_claimed_device(ac) for ac in acs_to_pair]

        # --- Devices: unclaimed "orphans", simulating an ESP32 that has already
        # called POST /device/initialize once but hasn't been linked yet. One
        # per AC in acs_pending_setup — the printed invite_code + that AC's id
        # is exactly what you'd POST to /device/link to finish pairing it. ---
        def get_or_create_pending_device(tag):
            existing = (
                db.query(models.Device)
                .filter(models.Device.status == "unclaimed", models.Device.ac_id.is_(None))
                .filter(models.Device.invite_code.like(f"{tag}%"))
                .first()
            )
            if existing:
                return existing
            secret_key = secrets.token_hex(32)
            invite_code = f"{tag}{secrets.token_hex(3).upper()}"[:20]
            device = models.Device(
                secret_key=secret_key,
                invite_code=invite_code,
                ac_id=None,
                status="unclaimed",
                is_online=True,
                last_seen_at=datetime.utcnow(),
            )
            db.add(device)
            db.flush()
            return device

        pending_devices = []  # (ac, device) pairs for the printout at the end
        for ac in acs_pending_setup:
            tag = "".join(w[0] for w in ac.device_name.split())[:4].upper()  # e.g. "Meeting Room AC" -> "MRA"
            device = get_or_create_pending_device(tag)
            pending_devices.append((ac, device))

        # --- ACSettings (one-to-one per AC, including pending ones — settings
        # exist independent of pairing so the dashboard doesn't 404 on them) ---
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
        get_or_create_settings(ac_lobby2, is_power_on=True, temperature=24.0, fan_speed="medium", mode="cool")
        get_or_create_settings(ac_meeting2, is_power_on=False, temperature=22.0, fan_speed="auto", mode="cool")
        get_or_create_settings(ac_living_room, is_power_on=True, temperature=24.0, fan_speed="low", mode="cool")
        get_or_create_settings(ac_bedroom, is_power_on=False, temperature=26.0, fan_speed="auto", mode="dry")
        get_or_create_settings(ac_living_room2, is_power_on=True, temperature=23.5, fan_speed="medium", mode="cool")
        get_or_create_settings(ac_kids_room, is_power_on=False, temperature=25.5, fan_speed="low", mode="cool")

        db.flush()

        # --- SensorReadings: 31 days, hourly, per Device — only for claimed
        # devices, since unclaimed/orphan devices aren't linked to an AC and
        # wouldn't have real sensor history to report yet. ---
        existing_reading_count = db.query(models.SensorReading).count()
        if existing_reading_count == 0:
            now = datetime.utcnow().replace(minute=0, second=0, microsecond=0)
            days_back = 31
            start = now - timedelta(days=days_back)

            reading_rows = []
            for device in claimed_devices:
                base_temp = random.uniform(23.0, 27.0)
                cumulative_energy = random.uniform(500.0, 1000.0)  # starting kWh (like a real meter)

                for i in range(days_back * 24):
                    ts = start + timedelta(hours=i)
                    hour = ts.hour

                    # daily curve peaking mid-afternoon, quiet overnight
                    day_factor = max(0.0, math.sin((hour - 6) / 18 * math.pi))
                    is_on = random.random() < (0.3 + 0.6 * day_factor)

                    if is_on:
                        power_usage = round(random.uniform(0.7, 1.6) * (0.6 + day_factor), 2)
                        current_consumption = round(power_usage * random.uniform(4.2, 4.8), 2)
                        surrounding_temperature = round(
                            base_temp - random.uniform(1.5, 4.0) * day_factor + random.uniform(-0.5, 0.5), 2
                        )
                        cumulative_energy += power_usage / 1000.0
                    else:
                        power_usage = 0.0
                        current_consumption = 0.0
                        surrounding_temperature = round(
                            base_temp + random.uniform(-1.0, 3.0) * day_factor, 2
                        )
                        cumulative_energy += 0.005

                    reading_rows.append({
                        "device_id": device.id,
                        "surrounding_temperature": surrounding_temperature,
                        "room_humidity": round(random.uniform(45.0, 65.0), 2),
                        "power_usage": power_usage,
                        "energy_usage": round(cumulative_energy, 3),
                        "current_consumption": current_consumption,
                        "voltage": round(random.uniform(217.0, 222.0), 2),
                        "hardware_power_on": is_on,
                        "timestamp": ts,
                    })

            db.bulk_insert_mappings(models.SensorReading, reading_rows)
            logger.info("Inserted %d sensor readings across %d devices", len(reading_rows), len(claimed_devices))
        else:
            logger.info("SensorReadings already populated (%d rows) — skipping", existing_reading_count)

        # --- Groups + GroupMembers (using ac_id) ---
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

        def add_group_members(group, acs):
            for ac in acs:
                exists = db.query(models.GroupMember).filter(
                    models.GroupMember.group_id == group.id, models.GroupMember.ac_id == ac.id
                ).first()
                if not exists:
                    db.add(models.GroupMember(group_id=group.id, ac_id=ac.id))

        office1_group = get_or_create_group(office1, "All Office ACs")
        add_group_members(office1_group, [ac_conf_room, ac_open_office, ac_reception])

        office2_group = get_or_create_group(office2, "Nimbus All ACs")
        add_group_members(office2_group, [ac_lobby2, ac_meeting2])

        home1_group = get_or_create_group(home1, "All Home ACs")
        add_group_members(home1_group, [ac_living_room, ac_bedroom])

        home2_group = get_or_create_group(home2, "Ahmed Family ACs")
        add_group_members(home2_group, [ac_living_room2, ac_kids_room])

        # --- Invites (basic + edge cases) ---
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
            office1, officemgr1_id, "employee", "OFFICEJOIN1",
            invite_type="reusable", status="pending", max_uses=10, use_count=0, used_by=[],
        )
        get_or_create_invite(
            home1, homeowner1_id, "familymember", "HOMEJOIN1",
            invite_type="reusable", status="pending", max_uses=5, use_count=0, used_by=[],
        )
        get_or_create_invite(
            office2, officemgr2_id, "employee", "EXPIRED1",
            invite_type="reusable", status="expired", max_uses=5, use_count=0, used_by=[],
            expires_at=datetime.utcnow() - timedelta(days=2),
        )
        get_or_create_invite(
            home2, homeowner2_id, "familymember", "USEDUP1",
            invite_type="reusable", status="accepted", max_uses=2, use_count=2,
            used_by=[created_users["family3"].id, created_users["multi1"].id],
        )
        get_or_create_invite(
            office1, officemgr1_id, "employee", "SNGLINV1",
            invite_type="single_use", status="pending", email="newhire@coolsense.io",
            max_uses=None, use_count=0, used_by=[],
        )

        db.commit()
        logger.info("Database population complete.")

        # --- Summary (truncated: just the essentials, no step-by-step walkthrough) ---
        print("=" * 70)
        print(f"office1.id={office1.id}  office2.id={office2.id}  home1.id={home1.id}  home2.id={home2.id}")
        print("Brands:", {b.brand_name: b.id for b in brands})
        print("ACs:", {ac.device_name: ac.id for ac in all_acs})

        print("Claimed devices (Device ID -> AC):")
        for device in claimed_devices:
            ac = db.query(models.AC).filter(models.AC.id == device.ac_id).first()
            print(f"  Device {device.id} (secret: {device.secret_key[:8]}...) -> AC: {ac.device_name if ac else 'None'}")

        print("Pending/unclaimed devices (invite_code -> target AC id):")
        pending_invite_codes = []
        for ac, device in pending_devices:
            print(f"  {device.invite_code} -> AC '{ac.device_name}' (ac_id={ac.id})")
            pending_invite_codes.append((ac.device_name, device.invite_code))
        print(f"Pending device invite codes: {pending_invite_codes}")

        print("Groups:", office1_group.id, office2_group.id, home1_group.id, home2_group.id)
        print(
            "Invite codes: OFFICEJOIN1 (valid), HOMEJOIN1 (valid), EXPIRED1 (expired), "
            "USEDUP1 (fully used), SNGLINV1 (single_use, email=newhire@coolsense.io)"
        )
        print("=" * 70)

    except Exception as e:
        db.rollback()
        error_summary = str(e.orig) if hasattr(e, "orig") else str(e)
        logger.error(f"Database population failed: {error_summary}")
        raise

    finally:
        db.close()
        logger.debug("Database session closed")


if __name__ == "__main__":
    populate_db()