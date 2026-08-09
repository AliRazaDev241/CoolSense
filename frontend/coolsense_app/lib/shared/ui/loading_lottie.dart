import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Shared loading visual, dropped in wherever the app is waiting on a
/// network call in the auth/onboarding chain:
///   - AuthGate's splash gap (status==unknown restoring session, and the
///     gap between login/register succeeding and resolveSession/
///     setActiveBuilding finishing)
///   - LoginScreen / RegisterScreen while the login/register call itself
///     is in flight
///   - CreateBuildingScreen while create + completeOnboarding are in flight
///   - The join-building dialog while join + completeOnboarding are in
///     flight
///
/// The asset (assets/ac_icon_light_mode.lottie) is now monotone (dark),
/// so a single export covers both themes — no need for a second themed
/// export. Instead it's recolored live via ColorFiltered(srcIn), which
/// retints every opaque pixel while preserving the shape's alpha, so it
/// reads dark-on-light in light mode and light-on-dark in dark mode.
///
/// The file is a dotLottie (.lottie) archive — a zip containing the real
/// animation JSON, not raw Lottie JSON — so it needs a custom decoder to
/// unzip and locate that JSON. Lottie.asset() would otherwise fail to
/// parse it directly.
class LoadingLottie extends StatelessWidget {
  const LoadingLottie({super.key, this.size = 160});

  final double size;

  static const _assetPath = 'assets/ac_icon_light_mode.lottie';

  static Future<LottieComposition?> _dotLottieDecoder(List<int> bytes) {
    return LottieComposition.decodeZip(
      bytes,
      filePicker: (files) {
        for (final file in files) {
          if (file.name.startsWith('animations/') &&
              file.name.endsWith('.json')) {
            return file;
          }
        }
        // Fallback: some dotLottie exports don't use the animations/
        // folder convention — take any top-level .json in the archive.
        for (final file in files) {
          if (file.name.endsWith('.json')) return file;
        }
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // onSurface is the theme's standard "icon/text on background" color —
    // it already resolves to something dark in light mode and something
    // light in dark mode, so this needs no manual per-theme color values.
    final tint = Theme.of(context).colorScheme.onSurface;

    return Center(
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
        child: Lottie.asset(
          _assetPath,
          width: size,
          height: size,
          decoder: _dotLottieDecoder,
        ),
      ),
    );
  }
}
