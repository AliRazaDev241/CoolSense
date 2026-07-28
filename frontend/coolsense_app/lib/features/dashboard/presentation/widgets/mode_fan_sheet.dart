import 'package:flutter/material.dart';

import '../../domain/ac_settings.dart';

const List<String> kAcModes = ['cool', 'heat', 'fan', 'dry', 'auto'];
const List<String> kFanSpeeds = ['auto', 'low', 'medium', 'high'];

/// Matches the reference BottomSheet.tsx: drag handle, 22px title,
/// selected row gets a muted background fill + trailing check.
class ModeFanSheet extends StatelessWidget {
  const ModeFanSheet({
    super.key,
    required this.showMode,
    required this.settings,
    required this.onClose,
    required this.onModeSelected,
    required this.onFanSelected,
  });

  final bool showMode;
  final AcSettings settings;
  final VoidCallback onClose;
  final ValueChanged<String> onModeSelected;
  final ValueChanged<String> onFanSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = showMode ? kAcModes : kFanSpeeds;
    final current = showMode ? settings.mode.value : settings.fanSpeed.value;
    final title = showMode ? 'Select Mode' : 'Fan Speed';

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onClose,
            child: Container(color: Colors.black.withValues(alpha: 0.4)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: GestureDetector(
            onTap: () {}, // swallow taps so they don't hit the backdrop
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final opt in options)
                    _OptionRow(
                      label: opt[0].toUpperCase() + opt.substring(1),
                      selected: opt == current,
                      onTap: () {
                        showMode ? onModeSelected(opt) : onFanSelected(opt);
                        onClose();
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? theme.colorScheme.surfaceContainerHighest
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              if (selected) const Icon(Icons.check, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
