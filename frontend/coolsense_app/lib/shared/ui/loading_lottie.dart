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
/// The asset (assets/ac_icon_light_mode.lottie) is multicolored, not
/// monochrome, and there's only one export right now — so the SAME asset
/// is used for both light and dark theme. No ColorFiltered/recolor logic
/// here. If/when separate themed exports exist, swap the asset path based
/// on `Theme.of(context).brightness` (or ThemeController.isDark) inside
/// build() below.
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
    return Center(
      child: Lottie.asset(
        _assetPath,
        width: size,
        height: size,
        decoder: _dotLottieDecoder,
      ),
    );
  }
}
