import 'package:flutter/material.dart';

import '../../../../shared/ui/card.dart';
import '../../domain/ac_settings.dart';

class TemperatureController extends StatelessWidget {
  const TemperatureController({
    super.key,
    required this.settings,
    required this.onTempChanged,
    required this.onTogglePower,
  });

  final AcSettings settings;
  final ValueChanged<double> onTempChanged;
  final VoidCallback onTogglePower;

  static const double minT = 16;
  static const double maxT = 32;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMixed = settings.temperature.isMixed;
    final displayTemp =
        isMixed ? settings.temperatureAnchor : settings.temperature.value;
    final powered = settings.isPowerOn.value;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: AppCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            if (isMixed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Mixed temperatures — showing anchor',
                  style: TextStyle(fontSize: 11, color: theme.colorScheme.outline),
                ),
              ),
            Text(
              '${displayTemp.toStringAsFixed(1)}°',
              style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Slider(
              value: displayTemp.clamp(minT, maxT),
              min: minT,
              max: maxT,
              divisions: ((maxT - minT) / 0.5).round(),
              label: displayTemp.toStringAsFixed(1),
              onChanged: powered ? onTempChanged : null,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  powered ? 'Power On' : 'Power Off',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Switch(value: powered, onChanged: (_) => onTogglePower()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}