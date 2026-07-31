import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/domain/auth_provider.dart';
import 'menu_screen_scaffold.dart';

/// Full-screen menu for Admin. No per-building role/badge (admins
/// skip building context — see AuthProvider.skipsBuildingContext), so
/// header shows username + a static "Smart AC Management" subtitle
/// instead of a role badge.
class AdminSideBar extends StatefulWidget {
  const AdminSideBar({super.key});

  @override
  State<AdminSideBar> createState() => _AdminSideBarState();
}

class _AdminSideBarState extends State<AdminSideBar> {
  String? _expanded; // 'username' | 'password' | null

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final username = auth.user?.username ?? 'Administrator';

    return MenuScreenScaffold(
      header: MenuProfileHeader(
        name: username,
        subtitle: 'Smart AC Management',
        badgeText: 'Admin',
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
        const MenuSection(
          title: 'Notification Manager',
          children: [
            MenuToggleRow(
              icon: Icons.warning_amber_outlined,
              iconColor: Color(0xFFEF4444),
              label: 'Error Alerts',
              value: true,
            ),
            MenuToggleRow(
              icon: Icons.favorite_border,
              iconColor: Color(0xFFEC4899),
              label: 'Device Health Alerts',
              value: true,
            ),
            MenuToggleRow(
              icon: Icons.build_outlined,
              iconColor: Color(0xFF7C6AED),
              label: 'Technician Activity',
              value: true,
              isLast: true,
            ),
          ],
        ),
      ],
      onLogout: () async {
        Navigator.of(context).pop();
        await context.read<AuthProvider>().logout();
      },
    );
  }
}
