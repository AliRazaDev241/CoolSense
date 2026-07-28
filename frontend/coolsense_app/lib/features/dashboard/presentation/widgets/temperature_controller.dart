import 'package:flutter/material.dart';

import '../../../../shared/ui/card.dart';
import '../../domain/ac_settings.dart';

/// Matches the reference TemperatureController.tsx: card with big temp
/// readout + thin progress bar, then a minus/power/plus control row,
/// then a room-temp/humidity info row. No Slider, no Switch — the
/// reference uses discrete +/-1° step buttons and a dedicated power
/// button.
class TemperatureController extends StatelessWidget {
  const TemperatureController({
    super.key,
    required this.settings,
    required this.onTempChanged,
    required this.onTogglePower,
    this.enabled = true,
    this.roomTemperature,
    this.roomHumidity,
  });

  final AcSettings settings;
  final ValueChanged<double> onTempChanged;
  final VoidCallback onTogglePower;
  final bool enabled;
  final double? roomTemperature;
  final double? roomHumidity;

  static const double minT = 16;
  static const double maxT = 32;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMixed = settings.temperature.isMixed;
    final displayTemp =
        (isMixed
                ? settings.temperatureAnchor
                : (settings.temperature.value ?? settings.temperatureAnchor))
            .clamp(minT, maxT);
    final powered = settings.isPowerOn.value ?? false;
    final percentage = ((displayTemp - minT) / (maxT - minT)).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Column(
        children: [
          // ── Temperature card ──────────────────────────────
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                Text(
                  'SET TEMPERATURE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.5,
                    color: theme.colorScheme.outline,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTemp.toStringAsFixed(0),
                      style: const TextStyle(
                        fontSize: 72,
                        fontWeight: FontWeight.bold,
                        height: 1,
                        letterSpacing: -2,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 16, left: 2),
                      child: Text(
                        '°C',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
                if (isMixed)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Mixed — showing anchor',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    height: 4,
                    child: Stack(
                      children: [
                        Container(color: theme.dividerColor),
                        FractionallySizedBox(
                          widthFactor: percentage,
                          child: Container(color: theme.colorScheme.onSurface),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${minT.toStringAsFixed(0)}°C',
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                    Text(
                      '${maxT.toStringAsFixed(0)}°C',
                      style: TextStyle(
                        fontSize: 10,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Minus / Power / Plus row ──────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StepBtn(
                label: '−',
                onTap: enabled
                    ? () => onTempChanged((displayTemp - 1).clamp(minT, maxT))
                    : null,
              ),
              _PowerBtn(on: powered, onTap: enabled ? onTogglePower : null),
              _StepBtn(
                label: '+',
                onTap: enabled
                    ? () => onTempChanged((displayTemp + 1).clamp(minT, maxT))
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Room info row ──────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _InfoStat(
                icon: Icons.thermostat_outlined,
                label: 'Room Temp',
                value: roomTemperature != null
                    ? '${roomTemperature!.toStringAsFixed(0)}°C'
                    : '--',
              ),
              Container(
                width: 1,
                height: 28,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                color: theme.dividerColor,
              ),
              _InfoStat(
                icon: Icons.water_drop_outlined,
                label: 'Humidity',
                value: roomHumidity != null
                    ? '${roomHumidity!.toStringAsFixed(0)}%'
                    : '--',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 72,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor, width: 2),
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w300),
          ),
        ),
      ),
    );
  }
}

class _PowerBtn extends StatelessWidget {
  const _PowerBtn({required this.on, required this.onTap});

  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: on ? theme.colorScheme.onSurface : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      elevation: on ? 4 : 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: on ? Colors.transparent : theme.dividerColor,
              width: 2,
            ),
          ),
          child: Icon(
            Icons.power_settings_new,
            size: 22,
            color: on ? theme.colorScheme.surface : theme.colorScheme.outline,
          ),
        ),
      ),
    );
  }
}

class _InfoStat extends StatelessWidget {
  const _InfoStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: theme.colorScheme.outline),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(fontSize: 11, color: theme.colorScheme.outline),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
