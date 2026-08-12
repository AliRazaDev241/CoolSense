import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:lottie/lottie.dart';

/// Looping spinner shown alongside [LoadingBar] wherever the app is
/// waiting on a network call — see [LoadingGate] for how the two combine.
///
/// Same dotLottie decode/cache pattern as the old LoadingLottie: the
/// first touch of the asset in the app's life has to unzip + parse
/// before it can animate, which races AuthGate's first frame on cold
/// start. Call [LoadingIcon.precache] once at startup to avoid that.
class LoadingIcon extends StatefulWidget {
  const LoadingIcon({super.key, this.size = 160});

  final double size;

  static const _assetPath = 'assets/loading_icon_dark_mode.lottie';

  static LottieComposition? _cachedComposition;
  static Future<LottieComposition>? _loadingFuture;

  static bool get isReady => _cachedComposition != null;
  static Future<void> precache() => _load();

  static Future<LottieComposition> _load() {
    return _loadingFuture ??= _decode();
  }

  static Future<LottieComposition> _decode() async {
    final data = await rootBundle.load(_assetPath);
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final composition = await _dotLottieDecoder(bytes);
    if (composition == null) {
      throw StateError(
        'Failed to decode $_assetPath: no JSON found in archive',
      );
    }
    _cachedComposition = composition;
    return composition;
  }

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
        for (final file in files) {
          if (file.name.endsWith('.json')) return file;
        }
        return null;
      },
    );
  }

  @override
  State<LoadingIcon> createState() => _LoadingIconState();
}

class _LoadingIconState extends State<LoadingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);

  LottieComposition? _composition;

  @override
  void initState() {
    super.initState();

    final cached = LoadingIcon._cachedComposition;
    if (cached != null) {
      _applyComposition(cached);
    } else {
      LoadingIcon._load().then((composition) {
        if (!mounted) return;
        setState(() => _applyComposition(composition));
      });
    }
  }

  void _applyComposition(LottieComposition composition) {
    _composition = composition;
    _controller
      ..duration = composition.duration
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // onSurface already resolves dark-on-light / light-on-dark per theme,
    // so the monochrome asset needs no separate light/dark export.
    final tint = Theme.of(context).colorScheme.onSurface;
    final composition = _composition;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: composition == null
          ? const SizedBox.shrink()
          : ColorFiltered(
              colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
              child: Lottie(
                composition: composition,
                controller: _controller,
                width: widget.size,
                height: widget.size,
              ),
            ),
    );
  }
}
