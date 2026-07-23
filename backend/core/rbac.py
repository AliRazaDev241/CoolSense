"""Implements Role Based Access Control (RBAC) for the application"""
from enum import Enum
from typing import Callable
from fastapi import Depends, HTTPException
from sqlalchemy.orm import Session
from core.auth import get_current_user
from core.db import get_db
import models


class Tier(str, Enum):
    ADMIN = "admin"
    TECHNICIAN = "technician"
    MANAGER = "manager"
    MEMBER = "member"


ROLE_TIER = {
    "admin": Tier.ADMIN,
    "technician": Tier.TECHNICIAN,
    "officemanager": Tier.MANAGER,
    "homeowner": Tier.MANAGER,
    "employee": Tier.MEMBER,
    "familymember": Tier.MEMBER,
}

# resource: action -> allowed tiers
PERMISSIONS = {
    "firmware": {"read": {Tier.ADMIN}, "write": {Tier.ADMIN}},
    "device_registry": {
        "read": {Tier.ADMIN, Tier.TECHNICIAN},
        "write": {Tier.ADMIN, Tier.TECHNICIAN},
    },
    "system_health": {"read": {Tier.ADMIN}},
    "building": {
        "read": {Tier.TECHNICIAN, Tier.MANAGER, Tier.MEMBER},
        "write": {Tier.MANAGER},
    },
    "ac_device": {
        "read": {Tier.TECHNICIAN, Tier.MANAGER, Tier.MEMBER},
        "write": {Tier.TECHNICIAN, Tier.MANAGER},
    },
    "ac_settings": {
        "read": {Tier.MANAGER, Tier.MEMBER},
        "write": {Tier.MANAGER, Tier.MEMBER},
    },
    "members": {"read": {Tier.MANAGER, Tier.MEMBER}, "write": {Tier.MANAGER}},
    "schedules": {"read": {Tier.MANAGER, Tier.MEMBER}, "write": {Tier.MANAGER}},
    "reports": {"read": {Tier.MANAGER}},
    "floor": {"read": {Tier.TECHNICIAN, Tier.MANAGER, Tier.MEMBER}, "write": {Tier.MANAGER}},
    "groups": {
        "read": {Tier.MANAGER, Tier.MEMBER},
        "write": {Tier.MANAGER},
    },
    "sensor_readings": {"read": {Tier.MANAGER, Tier.MEMBER}},
    "invite": {"read": {Tier.MANAGER}, "write": {Tier.MANAGER}},
    "technician_accounts": {"read": {Tier.ADMIN}, "write": {Tier.ADMIN}},
    "device_monitor": {"read": {Tier.ADMIN}},
    }


def has_permission(tier: Tier, resource: str, action: str) -> bool:
    return tier in PERMISSIONS.get(resource, {}).get(action, set())

def require_permission(resource: str, action: str, building_id_resolver: Callable):
    def checker(
        current_user: models.User = Depends(get_current_user),
        db: Session = Depends(get_db),
        building_id: int = Depends(building_id_resolver),
    ):
        # Global-role short-circuit: admin/technician bypass building membership entirely
        if current_user.global_role_id is not None:
            global_role = db.query(models.Role).filter(models.Role.id == current_user.global_role_id).first()
            global_tier = ROLE_TIER.get(global_role.role_name) if global_role else None
            if global_tier and has_permission(global_tier, resource, action):
                return current_user
        member = (
            db.query(models.Member)
            .filter(
                models.Member.building_id == building_id,
                models.Member.user_id == current_user.id,
                models.Member.is_active == True,
            )
            .first()
        )
        if not member:
            raise HTTPException(403, "Not a member of this building")

        role = db.query(models.Role).filter(models.Role.id == member.role_id).first()
        tier = ROLE_TIER.get(role.role_name) if role else None
        if tier is None or not has_permission(tier, resource, action):
            raise HTTPException(403, "Insufficient permissions")

        return current_user

    return checker

def require_membership(building_id_resolver: Callable):
    """
    Returns a FastAPI dependency that resolves building_id and confirms
    the current user is an active member, without checking any specific
    permission. Used where discovering your own role IS the request
    (e.g. GET /building/{building_id}/my-role).
    """

    def checker(
        current_user: models.User = Depends(get_current_user),
        db: Session = Depends(get_db),
        building_id: int = Depends(building_id_resolver),
    ):
        member = (
            db.query(models.Member)
            .filter(
                models.Member.building_id == building_id,
                models.Member.user_id == current_user.id,
                models.Member.is_active == True,
            )
            .first()
        )
        if not member:
            raise HTTPException(403, "Not a member of this building")
        return member

    return checker


def require_admin():
    """FastAPI dependency: allows only users with the global admin role"""

    def checker(
        current_user: models.User = Depends(get_current_user),
        db: Session = Depends(get_db),
    ):
        if current_user.global_role_id is None:
            raise HTTPException(403, "Admin access required")

        role = db.query(models.Role).filter(models.Role.id == current_user.global_role_id).first()
        tier = ROLE_TIER.get(role.role_name) if role else None
        if tier != Tier.ADMIN:
            raise HTTPException(403, "Admin access required")

        return current_user

    return checker