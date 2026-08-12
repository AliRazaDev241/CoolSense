import 'package:flutter/material.dart';

import 'loading_bar.dart';
import 'loading_icon.dart';

/// Replaces the old pattern of:
///   if (_loading) return Scaffold(body: LoadingLottie());
///   return Scaffold(...);
/// with:
///   return LoadingGate(isLoading: _loading, child: Scaffold(...));
///
/// A plain early-return swaps widgets the instant [isLoading] flips
/// false, which would cut [LoadingBar]'s snap-to-100% animation off
/// mid-flight. This gate stays on the loading visual until the bar
/// actually finishes, then swaps to [child].
class LoadingGate extends StatefulWidget {
  const LoadingGate({super.key, required this.isLoading, required this.child});

  final bool isLoading;
  final Widget child;

  @override
  State<LoadingGate> createState() => _LoadingGateState();
}

class _LoadingGateState extends State<LoadingGate> {
  late bool _showingLoader = widget.isLoading;

  @override
  void didUpdateWidget(covariant LoadingGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading && !oldWidget.isLoading) {
      // Re-armed (retry after an error) — show the loader again.
      setState(() => _showingLoader = true);
    }
    // isLoading -> false does NOT drop the loader here; that happens
    // in _handleBarFinished once LoadingBar's snap animation completes.
  }

  void _handleBarFinished() {
    if (!mounted || !_showingLoader) return;
    setState(() => _showingLoader = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_showingLoader) return widget.child;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LoadingIcon(),
            const SizedBox(height: 48),
            LoadingBar(
              isLoading: widget.isLoading,
              onFinished: _handleBarFinished,
            ),
          ],
        ),
      ),
    );
  }
}
