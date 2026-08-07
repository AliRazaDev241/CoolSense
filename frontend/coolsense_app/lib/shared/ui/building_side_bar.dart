import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/domain/auth_provider.dart';
import '../../features/notifications/domain/notification_preferences_provider.dart';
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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationPreferencesProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final username = auth.user?.username;
    final email = auth.email;
    final roleName = auth.role?.roleName ?? auth.tier;
    final prefs = context.watch<NotificationPreferencesProvider>();

    // Defaults (true) only matter before the first load resolves — once
    // loaded, these come straight from the backend's stored/default values.
    bool prefValue(String key) => prefs.values[key] ?? true;
    void setPref(String key, bool value) =>
        context.read<NotificationPreferencesProvider>().toggle(key, value);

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
            MenuToggleRow(
              icon: Icons.notifications_outlined,
              iconColor: const Color(0xFF22C55E),
              label: 'Push Notifications',
              value: prefValue('push_notifications'),
              onChanged: (v) => setPref('push_notifications', v),
            ),
            MenuToggleRow(
              icon: Icons.calendar_today_outlined,
              iconColor: const Color(0xFF7C6AED),
              label: 'Schedule Alerts',
              value: prefValue('schedule_alerts'),
              onChanged: (v) => setPref('schedule_alerts', v),
            ),
            MenuToggleRow(
              icon: Icons.air,
              iconColor: const Color(0xFF3B82F6),
              label: 'AC Control Alerts',
              value: prefValue('ac_control_alerts'),
              onChanged: (v) => setPref('ac_control_alerts', v),
              isLast: !auth.isManager,
            ),
            if (auth.isManager)
              MenuToggleRow(
                icon: Icons.group_outlined,
                iconColor: const Color(0xFFEC4899),
                label: 'Member Join Alerts',
                value: prefValue('member_join_alerts'),
                onChanged: (v) => setPref('member_join_alerts', v),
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