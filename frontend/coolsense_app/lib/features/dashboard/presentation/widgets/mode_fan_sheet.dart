import 'package:flutter/material.dart';

import '../../domain/ac_settings.dart';

const List<String> kAcModes = ['cool', 'heat', 'fan', 'dry', 'auto'];
const List<String> kFanSpeeds = ['auto', 'low', 'medium', 'high'];

/// Bottom-sheet-style overlay for picking Mode or Fan Speed. Matches the
/// mockup's BottomSheet: same widget, different list depending on which
/// control was tapped.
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
    final options = showMode ? kAcModes : kFanSpeeds;
    final current = showMode ? settings.mode.value : settings.fanSpeed.value;
    final title = showMode ? 'Select Mode' : 'Select Fan Speed';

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
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                for (final opt in options)
                  ListTile(
                    title: Text(opt[0].toUpperCase() + opt.substring(1)),
                    trailing: opt == current
                        ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                        : null,
                    onTap: () =>
                        showMode ? onModeSelected(opt) : onFanSelected(opt),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}