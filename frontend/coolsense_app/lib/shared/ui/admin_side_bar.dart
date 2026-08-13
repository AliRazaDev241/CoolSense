import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/domain/auth_provider.dart';
import '../../features/notifications/domain/notification_preferences_provider.dart';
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
    final username = auth.user?.username ?? 'Administrator';
    final prefs = context.watch<NotificationPreferencesProvider>();

    bool prefValue(String key) => prefs.values[key] ?? true;
    void setPref(String key, bool value) =>
        context.read<NotificationPreferencesProvider>().toggle(key, value);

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
              child: const _EditUsernameForm(),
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
              child: const _ChangePasswordForm(),
            ),
          ],
        ),
        const SizedBox(height: 20),
        MenuSection(
          title: 'Notification Manager',
          children: [
            MenuToggleRow(
              icon: Icons.warning_amber_outlined,
              iconColor: const Color(0xFFEF4444),
              label: 'Error Alerts',
              value: prefValue('error_alerts'),
              onChanged: (v) => setPref('error_alerts', v),
            ),
            MenuToggleRow(
              icon: Icons.favorite_border,
              iconColor: const Color(0xFFEC4899),
              label: 'Device Health Alerts',
              value: prefValue('device_health_alerts'),
              onChanged: (v) => setPref('device_health_alerts', v),
            ),
            MenuToggleRow(
              icon: Icons.build_outlined,
              iconColor: const Color(0xFF7C6AED),
              label: 'Technician Activity',
              value: prefValue('technician_activity'),
              onChanged: (v) => setPref('technician_activity', v),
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
class _EditUsernameForm extends StatefulWidget {
  const _EditUsernameForm();

  @override
  State<_EditUsernameForm> createState() => _EditUsernameFormState();
}

class _EditUsernameFormState extends State<_EditUsernameForm> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final username = _controller.text.trim();
    if (username.isEmpty) return;

    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.updateUsername(username);
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Username updated' : (auth.errorMessage ?? 'Failed to update username'),
        ),
      ),
    );
    if (ok) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            labelText: 'Username',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save Username'),
        ),
      ],
    );
  }
}

class _ChangePasswordForm extends StatefulWidget {
  const _ChangePasswordForm();

  @override
  State<_ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends State<_ChangePasswordForm> {
  final _current = TextEditingController();
  final _newPass = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _current.dispose();
    _newPass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.updatePassword(
      currentPassword: _current.text,
      newPassword: _newPass.text,
      confirmPassword: _confirm.text,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Password updated' : (auth.errorMessage ?? 'Failed to update password'),
        ),
      ),
    );
    if (ok) {
      _current.clear();
      _newPass.clear();
      _confirm.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _current,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'Current Password',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _newPass,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'New Password',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _confirm,
          obscureText: true,
          decoration: InputDecoration(
            labelText: 'Confirm Password',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Update Password'),
        ),
      ],
    );
  }
}