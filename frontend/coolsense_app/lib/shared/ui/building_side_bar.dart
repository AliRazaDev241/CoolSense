import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/domain/auth_provider.dart';
import 'menu_screen_scaffold.dart';

/// Full-screen menu for Manager/Member users. Opened via menuFadeRoute
/// from the hamburger in CoolSenseTopBar (see dashboard_shell.dart).
/// Technician invite-code section was dropped — no per-building backend
/// concept for it (technicians are a global tier, see architecture.md).
class BuildingSideBar extends StatefulWidget {
  const BuildingSideBar({super.key});

  @override
  State<BuildingSideBar> createState() => _BuildingSideBarState();
}

class _BuildingSideBarState extends State<BuildingSideBar> {
  String? _expanded; // 'username' | 'password' | null

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final username = auth.user?.username;
    final email = auth.email;
    final roleName = auth.role?.roleName ?? auth.tier;

    return MenuScreenScaffold(
      header: MenuProfileHeader(
        name: username,
        subtitle: email,
        badgeText: roleName,
      ),
      sections: [
        MenuSection(
          title: 'Account',
          children: [
            MenuExpandableRow(
              icon: Icons.person_outline,
              iconColor: const Color(0xFF7C6AED),
              label: 'Edit Username',
              isOpen: _expanded == 'username',
              onToggle: () => setState(
                () => _expanded = _expanded == 'username' ? null : 'username',
              ),
              child: const MenuDisabledForm(
                fields: ['Username'],
                saveLabel: 'Save Username',
              ),
            ),
            MenuExpandableRow(
              icon: Icons.lock_outline,
              iconColor: const Color(0xFFF59E0B),
              label: 'Change Password',
              isOpen: _expanded == 'password',
              onToggle: () => setState(
                () => _expanded = _expanded == 'password' ? null : 'password',
              ),
              isLast: true,
              child: const MenuDisabledForm(
                fields: [
                  'Current Password',
                  'New Password',
                  'Confirm Password',
                ],
                saveLabel: 'Update Password',
                obscure: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        MenuSection(
          title: 'Notification Manager',
          children: [
            const MenuToggleRow(
              icon: Icons.notifications_outlined,
              iconColor: Color(0xFF22C55E),
              label: 'Push Notifications',
              value: true,
            ),
            const MenuToggleRow(
              icon: Icons.calendar_today_outlined,
              iconColor: Color(0xFF7C6AED),
              label: 'Schedule Alerts',
              value: true,
            ),
            MenuToggleRow(
              icon: Icons.air,
              iconColor: const Color(0xFF3B82F6),
              label: 'AC Control Alerts',
              value: true,
              isLast: !auth.isManager,
            ),
            if (auth.isManager)
              const MenuToggleRow(
                icon: Icons.group_outlined,
                iconColor: Color(0xFFEC4899),
                label: 'Member Join Alerts',
                value: false,
                isLast: true,
              ),
          ],
        ),
      ],
      onLogout: () async {
        Navigator.of(context).pop(); // close the menu screen first
        await context.read<AuthProvider>().logout();
        // No explicit navigation — main.dart's auth gate watches
        // AuthProvider.status and swaps to login once it flips.
      },
    );
  }
}
