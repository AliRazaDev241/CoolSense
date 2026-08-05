// shared/ui/shimmer_box.dart
//
// Generic left-to-right shimmer placeholder. No external package —
// hand-rolled AnimationController + ShaderMask gradient sweep.
// Reusable across any screen's loading state (stats, dashboard, floor...).

import 'package:flutter/material.dart';

class ShimmerBox extends StatefulWidget {
  const ShimmerBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = 8,
  });

  final double? width; // null = fill available width (wrap in Expanded)
  final double height;
  final double borderRadius;

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.colorScheme.surfaceContainerHigh;
    final highlight = theme.colorScheme.surfaceContainerHighest;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: DecoratedBox(
          decoration: BoxDecoration(color: base),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (rect) {
                  // Band travels from fully-left-of-box to fully-right-of-box
                  // over one animation cycle -> left-to-right sweep.
                  final dx = _controller.value * 3 - 1; // -1 .. 2
                  return LinearGradient(
                    begin: Alignment(dx - 1, 0),
                    end: Alignment(dx, 0),
                    colors: [base, highlight, base],
                  ).createShader(rect);
                },
                child: const SizedBox.expand(),
              );
            },
          ),
        ),
      ),
    );
  }
}
