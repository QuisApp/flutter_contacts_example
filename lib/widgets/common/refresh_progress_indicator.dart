import 'package:flutter/material.dart';

class RefreshProgressIndicator extends StatefulWidget {
  final bool isRefreshing;
  final double height;

  const RefreshProgressIndicator({
    super.key,
    required this.isRefreshing,
    this.height = 3,
  });

  @override
  State<RefreshProgressIndicator> createState() =>
      _RefreshProgressIndicatorState();
}

class _RefreshProgressIndicatorState extends State<RefreshProgressIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_controller.isAnimating) {
        _controller.repeat();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (mounted && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !widget.isRefreshing,
      child: Opacity(
        opacity: widget.isRefreshing ? 1.0 : 0.0,
        child: SizedBox(
          height: widget.height,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (_, _) {
              final value = _controller.value;
              final width = 0.4;
              final base = Colors.blue.shade400.withValues(alpha: 0.3);
              final peak = Colors.blue.shade300;
              final center = value;
              final left = (center - width * 0.5).clamp(0.0, 1.0);
              final right = (center + width * 0.5).clamp(0.0, 1.0);
              final stops = <double>[0.0];
              final colors = <Color>[base];

              if (left > 0.0 && left < 1.0) {
                stops.add(left);
                colors.add(base);
              }

              if (center > 0.0 && center < 1.0) {
                stops.addAll([
                  (center - 0.08).clamp(0.0, 1.0),
                  center,
                  (center + 0.08).clamp(0.0, 1.0),
                ]);
                colors.addAll([
                  Colors.blue.shade400.withValues(alpha: 0.6),
                  peak,
                  Colors.blue.shade400.withValues(alpha: 0.6),
                ]);
              }

              if (right > 0.0 && right < 1.0 && right > stops.last) {
                stops.add(right);
                colors.add(base);
              }

              stops.add(1.0);
              colors.add(base);

              return Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: colors,
                    stops: stops,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
