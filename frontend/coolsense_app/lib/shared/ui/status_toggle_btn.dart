// shared/ui/status_toggle_btn.dart
import 'package:flutter/material.dart';

/// Matches App.tsx's StatusToggleBtn: icon over label, one of three
/// equal-width segments inside a bordered row (Power / Eco / Schedule).
/// Wrap three of these + two 1px dividers in a bordered container at
/// the call site (see ScheduleScreen mockup) — this widget only handles
/// a single segment's own tap + filled/unfilled look.
class StatusToggleBtn extends StatelessWidget {
  const StatusToggleBtn({
    super.key,
    required this.icon,
    required this.label,
    required this.on,
    this.onToggle,
  });

  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fg = on ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant;

    return Expanded(
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}