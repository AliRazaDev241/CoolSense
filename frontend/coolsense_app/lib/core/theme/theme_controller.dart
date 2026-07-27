import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'palettes.dart';

enum AppThemeChoice { ultraLiteArctic, deepFrostDark }

/// App-wide theme switch. shared/widgets/top_bar.dart's moon/sun icon
/// calls `context.read<ThemeController>().toggle()`; MaterialApp reads
/// `context.watch<ThemeController>().themeData`. Choice is persisted so
/// it survives restarts.
class ThemeController extends ChangeNotifier {
  ThemeController({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _storageKey = 'theme_choice';

  AppThemeChoice choice = AppThemeChoice.ultraLiteArctic;

  ThemeData get themeData => switch (choice) {
        AppThemeChoice.ultraLiteArctic => AppPalettes.ultraLiteArctic,
        AppThemeChoice.deepFrostDark => AppPalettes.deepFrostDark,
      };

  bool get isDark => choice == AppThemeChoice.deepFrostDark;

  /// Call once at app startup to restore the saved choice before first
  /// paint (or right after — MaterialApp will just rebuild once).
  Future<void> restore() async {
    try {
      final saved = await _storage.read(key: _storageKey);
      if (saved == AppThemeChoice.deepFrostDark.name) {
        choice = AppThemeChoice.deepFrostDark;
        notifyListeners();
      }
    } catch (_) {
      // Fallback to default theme on storage read failure
    }
  }

  Future<void> toggle() async {
    choice = isDark
        ? AppThemeChoice.ultraLiteArctic
        : AppThemeChoice.deepFrostDark;
    await _storage.write(key: _storageKey, value: choice.name);
    notifyListeners();
  }
}