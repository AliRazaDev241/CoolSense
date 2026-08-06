import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/constants.dart';
import '../../../shared/ui/card.dart';
import '../domain/logs_models.dart';
import '../domain/logs_provider.dart';
import 'logs_skeleton_screen.dart';

/// Body for AdminTab.logs. Chip row selects one of the 5 log types;
/// selecting a chip reloads that type's entries. No search/level filter
/// in the UI yet — LogsService supports both if that's added later.
class LogsScreen extends StatefulWidget {
  const LogsScreen({super.key});

  @override
  State<LogsScreen> createState() => _LogsScreenState();
}

class _LogsScreenState extends State<LogsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<LogsProvider>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LogsProvider>();

    return Column(
      children: [
        SizedBox(
          height:
              50, // increased from 44 — enough room for chip content + padding
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            itemCount: LogType.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, i) {
              final type = LogType.values[i];
              return _FilterChip(
                label: type.label,
                active: provider.selectedType == type,
                onTap: () => context.read<LogsProvider>().selectType(type),
              );
            },
          ),
        ),
        const Divider(height: 1),
        Expanded(child: _LogBody(provider: provider)),
      ],
    );
  }
}

class _LogBody extends StatelessWidget {
  const _LogBody({required this.provider});

  final LogsProvider provider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (provider.isLoading && provider.entries.isEmpty) {
      return const LogsSkeletonView();
    }

    if (provider.errorMessage != null && provider.entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                provider.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: AppSpacing.md),
              OutlinedButton(
                onPressed: () => context.read<LogsProvider>().load(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<LogsProvider>().load(),
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          if (provider.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xl),
              child: Center(
                child: Text(
                  'No log entries.',
                  style: TextStyle(color: theme.hintColor),
                ),
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < provider.entries.length; i++) ...[
                    _LogLine(entry: provider.entries[i]),
                    if (i < provider.entries.length - 1)
                      Divider(height: 1, color: theme.dividerColor),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LogLine extends StatelessWidget {
  const _LogLine({required this.entry});

  final LogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Text(
        entry.formattedLine,
        style: TextStyle(
          fontFamily: 'monospace',
          fontSize: 10.5,
          height: 1.5,
          color: _colorForLevel(theme, entry.level),
        ),
      ),
    );
  }

  Color _colorForLevel(ThemeData theme, String level) {
    switch (level.toUpperCase()) {
      case 'ERROR':
        return theme.colorScheme.error;
      case 'WARNING':
        return Colors.orange.shade700;
      default:
        return theme.colorScheme.onSurface;
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? theme.colorScheme.onSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? theme.colorScheme.onSurface : theme.dividerColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active
                ? theme.colorScheme.surface
                : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
