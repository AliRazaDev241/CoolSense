import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:lottie/lottie.dart';

/// Non-looping progress bar. While [isLoading] is true it crawls from 0%
/// toward a capped ~85% using an ease-out curve (fast start, slow creep —
/// per the design ask). The moment [isLoading] flips to false it snaps
/// quickly from wherever it stalled up to 100% and fires [onFinished]
/// once. It never reaches 100% on its own — only a real "done" signal
/// finishes it, so it can't lie about progress it doesn't have.
///
/// Progress is driven entirely by our own [AnimationController], not the
/// composition's native duration/easing — same dotLottie decode/cache
/// pattern as [LoadingIcon], just a separate cache keyed to this asset.
class LoadingBar extends StatefulWidget {
  const LoadingBar({
    super.key,
    required this.isLoading,
    this.onFinished,
    this.width = 200,
    this.height = 14,
  });

  final bool isLoading;
  final VoidCallback? onFinished;
  final double width;
  final double height;

  static const _assetPath = 'assets/loading_bar_dark_mode.lottie';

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
  State<LoadingBar> createState() => _LoadingBarState();
}

class _LoadingBarState extends State<LoadingBar>
    with SingleTickerProviderStateMixin {
  // Visual ceiling while still waiting — keeps the snap-to-finish a
  // distinct, visible event instead of the bar quietly reaching 100%
  // on its own and having nothing left to "snap" to.
  static const double _pendingCap = 0.85;

  // Long relative to a typical API call on purpose — this phase isn't
  // meant to match real latency, just to *feel* like it's climbing.
  // Curves.easeOutCubic gives the fast-start/slow-crawl behavior.
  static const Duration _pendingDuration = Duration(seconds: 6);

  static const Duration _finishDuration = Duration(milliseconds: 350);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _pendingDuration,
  );

  LottieComposition? _composition;
  bool _hasFinished = false;

  @override
  void initState() {
    super.initState();

    final cached = LoadingBar._cachedComposition;
    if (cached != null) {
      _composition = cached;
    } else {
      LoadingBar._load().then((composition) {
        if (!mounted) return;
        setState(() => _composition = composition);
      });
    }

    if (widget.isLoading) {
      _controller.animateTo(_pendingCap, curve: Curves.easeOutCubic);
    } else {
      // Mounted already-done — jump straight to complete, no snap to show.
      _controller.value = 1.0;
      _hasFinished = true;
    }
  }

  @override
  void didUpdateWidget(covariant LoadingBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLoading && !widget.isLoading) {
      _playFinish();
    } else if (!oldWidget.isLoading && widget.isLoading) {
      // Re-armed (e.g. retry after an error) — crawl again from scratch.
      _hasFinished = false;
      _controller.duration = _pendingDuration;
      _controller.value = 0;
      _controller.animateTo(_pendingCap, curve: Curves.easeOutCubic);
    }
  }

  Future<void> _playFinish() async {
    if (_hasFinished) return;
    _controller.duration = _finishDuration;
    await _controller.animateTo(1.0, curve: Curves.easeOut);
    if (!mounted) return;
    _hasFinished = true;
    widget.onFinished?.call();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tint = Theme.of(context).colorScheme.onSurface;
    final composition = _composition;

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: composition == null
          ? const SizedBox.shrink()
          : ColorFiltered(
              colorFilter: ColorFilter.mode(tint, BlendMode.srcIn),
              child: Lottie(
                composition: composition,
                controller: _controller,
                animate: false, // Forces Lottie to obey the external controller
                width: widget.width,
                height: widget.height,
                fit: BoxFit.fill,
              ),
            ),
    );
  }
}
