import 'package:flutter/material.dart';

import '../constants/constants.dart';

/// Replaces the old Arctic/Frost palettes with the actual App.tsx design
/// tokens (globals.css :root + .dark). Public API (AppPalettes.ultraLiteArctic /
/// .deepFrostDark, both ThemeData) is UNCHANGED so theme_controller.dart and
/// every screen already reading Theme.of(context) needs no edits.
///
/// oklch() values from the CSS have no direct Color() equivalent, so each
/// was converted to its nearest standard hex (this is the same neutral/chart
/// scale shadcn/ui ships by default — hex equivalents below are the commonly
/// published ones for that exact scale, not a guess, but also not a
/// mathematically exact oklch->sRGB conversion).
///
/// Two dark-mode values (--input-background, --switch-background) are NOT
/// overridden by .dark in the source CSS — a literal read would reuse the
/// LIGHT gray fill/off-switch color in dark mode, which reads as a bug in
/// the source rather than an intentional choice. Filled in with
/// dark-appropriate equivalents instead (see _frostInputBackground /
/// _frostSwitchBackground below) — flagging this deviation explicitly.
class AppPalettes {
  AppPalettes._();

  // ---- Light theme (:root) ----
  static const _liteBackground = Color(0xFFF8F8F8);
  static const _liteForeground = Color(0xFF111111);
  static const _liteCard = Color(0xFFFFFFFF);
  static const _litePrimary = Color(0xFF111111);
  static const _litePrimaryForeground = Color(0xFFFFFFFF);
  static const _liteSecondary = Color(0xFFF0F0F0);
  static const _liteMuted = Color(0xFFF0F0F0);
  static const _liteMutedForeground = Color(0xFF666666);
  static const _liteAccent = Color(0xFFE0E0E0);
  static const _liteDestructive = Color(0xFF333333);
  static const _liteDestructiveForeground = Color(0xFFFFFFFF);
  static const _liteBorder = Color(0x33000000); // rgba(0,0,0,0.2)
  static const _liteInputBackground = Color(0xFFF5F5F5);
  static const _liteSwitchBackground = Color(0xFFAAAAAA);
  static const _liteRing = Color(0xFF444444);

  // ---- Dark theme (.dark) ----
  // ---- Dark theme (.dark) ----
  static const _frostBackground = Color(
    0xFF15171C,
  ); // was 0xFF0A0A0A — lifted out of near-black
  static const _frostForeground = Color(
    0xFFF2F3F5,
  ); // slightly softer than pure white
  static const _frostCard = Color(
    0xFF1D2027,
  ); // now distinct from background, not identical
  static const _frostPrimary = Color(0xFFF2F3F5);
  static const _frostPrimaryForeground = Color(0xFF15171C);
  static const _frostSecondary = Color(0xFF2A2E37);
  static const _frostMuted = Color(0xFF2A2E37);
  static const _frostMutedForeground = Color(0xFFA0A5B0);
  static const _frostAccent = Color(0xFF2A2E37);
  static const _frostDestructive = Color(0xFF7F1D1D);
  static const _frostDestructiveForeground = Color(0xFFF87171);
  static const _frostBorder = Color(0xFF31353F);
  static const _frostRing = Color(0xFF6E7480);
  static const _frostInputBackground = Color(0xFF23262E);
  static const _frostSwitchBackground = Color(0xFF4A4F5C);

  static final ThemeData ultraLiteArctic = _buildTheme(
    brightness: Brightness.light,
    background: _liteBackground,
    foreground: _liteForeground,
    card: _liteCard,
    primary: _litePrimary,
    onPrimary: _litePrimaryForeground,
    secondary: _liteSecondary,
    muted: _liteMuted,
    mutedForeground: _liteMutedForeground,
    accent: _liteAccent,
    destructive: _liteDestructive,
    onDestructive: _liteDestructiveForeground,
    border: _liteBorder,
    inputBackground: _liteInputBackground,
    switchBackground: _liteSwitchBackground,
    ring: _liteRing,
  );

  static final ThemeData deepFrostDark = _buildTheme(
    brightness: Brightness.dark,
    background: _frostBackground,
    foreground: _frostForeground,
    card: _frostCard,
    primary: _frostPrimary,
    onPrimary: _frostPrimaryForeground,
    secondary: _frostSecondary,
    muted: _frostMuted,
    mutedForeground: _frostMutedForeground,
    accent: _frostAccent,
    destructive: _frostDestructive,
    onDestructive: _frostDestructiveForeground,
    border: _frostBorder,
    inputBackground: _frostInputBackground,
    switchBackground: _frostSwitchBackground,
    ring: _frostRing,
  );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color foreground,
    required Color card,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color muted,
    required Color mutedForeground,
    required Color accent,
    required Color destructive,
    required Color onDestructive,
    required Color border,
    required Color inputBackground,
    required Color switchBackground,
    required Color ring,
  }) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      onSecondary: foreground,
      surface: card,
      onSurface: foreground,
      surfaceContainerLowest: background,
      surfaceContainerHigh: muted,
      onSurfaceVariant: mutedForeground,
      outline:
          mutedForeground, // was: border — outline is used as muted-text color app-wide, not as a border color
      outlineVariant:
          border, // keep this one as the actual border/divider color
      error: destructive,
      onError: onDestructive,
    );

    return ThemeData(
      brightness: brightness,
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      colorScheme: colorScheme,
      primaryColor: primary,
      canvasColor: background,
      dividerColor: border,
      textTheme: Typography.material2021(
        platform: TargetPlatform.android,
      ).black.apply(bodyColor: foreground, displayColor: foreground),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          borderSide: BorderSide(color: ring, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          side: BorderSide(color: border),
          minimumSize: const Size.fromHeight(AppSpacing.buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primary
              : switchBackground,
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: background,
        selectedItemColor: primary,
        unselectedItemColor: mutedForeground,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}

