// shared/ui/day_chip.dart
import 'package:flutter/material.dart';

/// Matches App.tsx's DayChip: single-letter circular chip, filled when
/// active. Purely presentational — wrap in GestureDetector/InkWell at
/// the call site if it needs to be tappable (list view is read-only,
/// the add/edit form makes it tappable).
class DayChip extends StatelessWidget {
  const DayChip({super.key, required this.day, required this.active});

  final String day;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? theme.colorScheme.primary : theme.colorScheme.surfaceContainerHigh,
        border: active ? null : Border.all(color: theme.dividerColor),
      ),
      child: Text(
        day,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: active ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}