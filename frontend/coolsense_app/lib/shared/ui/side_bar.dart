import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/domain/auth_provider.dart';
import '../../core/constants/constants.dart';

/// Opened via the top bar's hamburger (Scaffold.of(context).openDrawer()).
/// Header shows the app name + current user's identity (from GET
/// /auth/me: username, email, role_name), then two disabled placeholder
/// entries previewing future functionality, then logout.
class AppSidebar extends StatelessWidget {
  const AppSidebar({super.key});

  static const double _drawerWidth = 260;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();

    // NOTE: assumes `auth.user` has `username`/`email`, and that
    // `auth.roleName` (or equivalent) surfaces auth/me's `role_name`
    // directly. If AuthProvider/AuthService currently only exposes
    // `tier` + `role?.roleName` (from the per-building my-role call),
    // you'll need to add a `roleName` getter there that reads it off
    // the /auth/me response instead — flag if that's not wired yet.
    final username = auth.user?.username;
    final email = auth.email; // was auth.user?.email — User has no email field
    final roleName =
        auth.role?.roleName ?? auth.tier; // was auth.roleName ?? ...

    return Drawer(
      width: _drawerWidth,
      backgroundColor: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // App identity + current user header, replaces the plain
            // "Menu" label. Matches top bar height for visual continuity.
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: theme.dividerColor, width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'CoolSense',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (username != null)
                    Text(
                      username,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (email != null)
                    Text(
                      email,
                      style: TextStyle(fontSize: 12, color: theme.hintColor),
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (roleName != null) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(
                          alpha: 0.12,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        roleName.toString().toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Placeholder items for future functionality — disabled/greyed
            // until backend + screens exist.
            _PlaceholderTile(
              icon: Icons.vpn_key_outlined,
              label: 'Technician Access Code',
              // "Generate Service Code" renamed — this is clearer about
              // what it does: issues a temporary, scoped credential that
              // lets a technician into a Manager's dashboard to do setup.
              subtitle: 'Coming soon',
            ),
            _PlaceholderTile(
              icon: Icons.settings_outlined,
              label: 'Settings',
              subtitle: 'Coming soon',
            ),

            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    Navigator.of(context).pop(); // close the drawer first
                    await context.read<AuthProvider>().logout();
                    // No explicit navigation here — main.dart's auth gate
                    // watches AuthProvider.status and swaps to the login
                    // screen automatically once status flips.
                  },
                  icon: const Icon(Icons.logout, size: 20),
                  label: const Text('Logout'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderTile extends StatelessWidget {
  const _PlaceholderTile({
    required this.icon,
    required this.label,
    required this.subtitle,
  });

  final IconData icon;
  final String label;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final greyed = theme.disabledColor;

    return ListTile(
      enabled: false,
      leading: Icon(icon, color: greyed, size: 20),
      title: Text(label, style: TextStyle(color: greyed, fontSize: 14)),
      subtitle: Text(subtitle, style: TextStyle(color: greyed, fontSize: 11)),
      dense: true,
    );
  }
}
