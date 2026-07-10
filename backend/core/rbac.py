"""Implements Role Based Access Control (RBAC) for the application"""

from enum import Enum
from fastapi import Depends, HTTPException
from auth import (
    get_current_user,
)  # wherever your current get_current_user actually lives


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
        "read": {Tier.TECHNICIAN, Tier.MANAGER, Tier.MEMBER},
        "write": {Tier.TECHNICIAN, Tier.MANAGER, Tier.MEMBER},
    },
    "members": {"read": {Tier.MANAGER, Tier.MEMBER}, "write": {Tier.MANAGER}},
    "schedules": {"read": {Tier.MANAGER, Tier.MEMBER}, "write": {Tier.MANAGER}},
    "reports": {"read": {Tier.MANAGER}},
}


def has_permission(tier: Tier, resource: str, action: str) -> bool:
    return tier in PERMISSIONS.get(resource, {}).get(action, set())


def require_permission(resource: str, action: str):
    def checker(current_user=Depends(get_current_user)):
        tier = ROLE_TIER[current_user.role.role_name]
        if not has_permission(tier, resource, action):
            raise HTTPException(403, "Insufficient permissions")
        return current_user

    return checker
