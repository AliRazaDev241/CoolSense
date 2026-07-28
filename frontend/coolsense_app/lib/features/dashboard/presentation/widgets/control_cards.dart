import 'package:flutter/material.dart';

import '../../../../shared/ui/card.dart';
import '../../domain/ac_settings.dart';

class ControlCards extends StatelessWidget {
  const ControlCards({
    super.key,
    required this.settings,
    required this.onModeTap,
    required this.onFanTap,
    required this.onToggleSwing,
    required this.onToggleEco,
    this.enabled = true,
  });

  final AcSettings settings;
  final VoidCallback onModeTap;
  final VoidCallback onFanTap;
  final VoidCallback onToggleSwing;
  final VoidCallback onToggleEco;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _SelectTile(
                  label: 'Mode',
                  value: settings.mode.isMixed
                      ? 'Mixed'
                      : (settings.mode.value ?? '--'),
                  onTap: onModeTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SelectTile(
                  label: 'Fan Speed',
                  value: settings.fanSpeed.isMixed
                      ? 'Mixed'
                      : (settings.fanSpeed.value ?? '--'),
                  onTap: onFanTap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ToggleTile(
                  label: 'Swing',
                  value: settings.swingEnabled.value ?? false,
                  isMixed: settings.swingEnabled.isMixed,
                  onChanged: enabled ? (_) => onToggleSwing() : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ToggleTile(
                  label: 'Eco Mode',
                  value: settings.ecoMode.value ?? false,
                  isMixed: settings.ecoMode.isMixed,
                  onChanged: enabled ? (_) => onToggleEco() : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SelectTile extends StatelessWidget {
  const _SelectTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                letterSpacing: 1.5,
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 16,
                  color: theme.colorScheme.outline,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.label,
    required this.value,
    required this.isMixed,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final bool isMixed;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              isMixed ? '$label (Mixed)' : label,
              style: const TextStyle(fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
