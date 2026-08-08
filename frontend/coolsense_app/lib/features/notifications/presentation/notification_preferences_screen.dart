import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../../../shared/ui/top_bar.dart';
import '../domain/notification_preferences_provider.dart';

/// Label + icon for each known preference key, matching the mockups
/// exactly. Unknown keys (e.g. a new toggle added backend-side before
/// this map is updated) fall back to a title-cased version of the key
/// and a generic bell icon, so the screen never breaks on a new key —
/// it just looks a little generic until this map is updated.
const Map<String, ({String label, IconData icon})> _preferenceMeta = {
  'error_alerts': (label: 'Error Alerts', icon: Icons.warning_amber_outlined),
  'device_health_alerts': (label: 'Device Health Alerts', icon: Icons.favorite_outline),
  'technician_activity': (label: 'Technician Activity', icon: Icons.build_outlined),
  'push_notifications': (label: 'Push Notifications', icon: Icons.notifications_outlined),
  'schedule_alerts': (label: 'Schedule Alerts', icon: Icons.calendar_month_outlined),
  'ac_control_alerts': (label: 'AC Control Alerts', icon: Icons.air_outlined),
  'member_join_alerts': (label: 'Member Join Alerts', icon: Icons.person_outline),
};

({String label, IconData icon}) _metaFor(String key) {
  return _preferenceMeta[key] ??
      (
        label: key
            .split('_')
            .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' '),
        icon: Icons.notifications_outlined,
      );
}

/// Pushed via Navigator (from the sidebar, once wired). Renders whatever
/// preference keys the backend returns for the current user's tier —
/// no role-detection logic needed here, the backend already decided
/// which keys apply
class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() => _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState extends State<NotificationPreferencesScreen> {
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
    final theme = Theme.of(context);
    final provider = context.watch<NotificationPreferencesProvider>();
    final keys = provider.values.keys.toList();

    return Scaffold(
      appBar: CoolSenseTopBar(
        title: 'Notification Manager',
        showBack: true,
        onBack: () => Navigator.of(context).pop(),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                provider.errorMessage!,
                style: TextStyle(color: theme.colorScheme.error, fontSize: 13),
              ),
            ),
          if (provider.isLoading && keys.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (keys.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xl),
              child: Center(
                child: Text(
                  'No notification categories for your role yet.',
                  style: TextStyle(color: theme.hintColor),
                ),
              ),
            )
          else
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < keys.length; i++) ...[
                    _PreferenceRow(
                      prefKey: keys[i],
                      value: provider.values[keys[i]]!,
                      onChanged: (v) =>
                          context.read<NotificationPreferencesProvider>().toggle(keys[i], v),
                    ),
                    if (i < keys.length - 1) Divider(height: 1, color: theme.dividerColor),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _PreferenceRow extends StatelessWidget {
  const _PreferenceRow({
    required this.prefKey,
    required this.value,
    required this.onChanged,
  });

  final String prefKey;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = _metaFor(prefKey);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(meta.icon, size: 18, color: theme.hintColor),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              meta.label,
              style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface),
            ),
          ),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}