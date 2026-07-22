// shared/ui/card.dart
import 'package:flutter/material.dart';

import '../../core/constants/constants.dart';

/// Matches App.tsx's Card: bordered rounded container, no elevation.
/// Just a padding+decoration wrapper — NOT Flutter's Card widget, to
/// avoid pulling in Material's shadow/elevation defaults.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: theme.dividerColor),
      ),
      child: child,
    );
  }
}