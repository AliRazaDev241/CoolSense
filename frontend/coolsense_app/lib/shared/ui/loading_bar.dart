import 'package:flutter/material.dart';

/// Non-looping progress bar, drawn directly (no Lottie asset). While
/// [isLoading] is true it crawls from 0% toward a capped ~85% using an
/// ease-out curve (fast start, slow creep — per the design ask). The
/// moment [isLoading] flips to false it snaps quickly from wherever it
/// stalled up to 100% and fires [onFinished] once. It never reaches
/// 100% on its own — only a real "done" signal finishes it, so it can't
/// lie about progress it doesn't have.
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

  // No asset to decode/cache anymore — kept as no-ops purely so callers
  // (main.dart's `await LoadingBar.precache();`) don't need to change.
  // Safe to delete that line entirely if you want to tidy main.dart up.
  static bool get isReady => true;
  static Future<void> precache() async {}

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
  static const Duration _pendingDuration = Duration(seconds: 6);

  static const Duration _finishDuration = Duration(milliseconds: 350);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _pendingDuration,
  );

  bool _hasFinished = false;

  @override
  void initState() {
    super.initState();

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
    final radius = BorderRadius.circular(widget.height / 2);

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            // Track
            Container(
              width: widget.width,
              height: widget.height,
              color: tint.withOpacity(0.15),
            ),
            // Fill — width driven straight off the same controller/curve
            // logic the Lottie version used, just painted instead of
            // played back as a composition.
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: widget.width * _controller.value.clamp(0.0, 1.0),
                  child: Container(color: tint),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
