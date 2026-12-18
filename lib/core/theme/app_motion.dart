import 'dart:async';

import 'package:flutter/material.dart';

import 'tokens.dart';

/// Timing and curve tokens for Partilha UI motion.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration entrance = Duration(milliseconds: 320);
  static const Duration radar = Duration(milliseconds: 2400);
  static const Duration scanner = Duration(milliseconds: 2000);

  static const Curve standardCurve = Cubic(0.2, 0.8, 0.2, 1);

  /// Returns `true` when continuous ambient animations should run.
  ///
  /// Respects the platform's reduced-motion setting (`AGENTS.md` §50) and
  /// stays static under `flutter test` so `pumpAndSettle()` never hangs on
  /// infinite tickers.
  static bool shouldAnimateAmbient(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return false;
    return WidgetsBinding.instance.runtimeType == WidgetsFlutterBinding;
  }
}

/// Fades and lifts [child] into place on mount.
class FadeSlideEntrance extends StatelessWidget {
  const FadeSlideEntrance({
    required this.child,
    this.offsetY = 12,
    this.duration = AppMotion.entrance,
    super.key,
  });

  final Widget child;
  final double offsetY;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: AppMotion.standardCurve,
      builder: (BuildContext context, double t, Widget? builtChild) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * offsetY),
            child: builtChild,
          ),
        );
      },
      child: child,
    );
  }
}

/// Subtle tactile scale feedback on press.
class PressScale extends StatefulWidget {
  const PressScale({required this.child, this.onTap, super.key});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = true),
      onPointerUp: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = false),
      onPointerCancel: widget.onTap == null
          ? null
          : (_) => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: (!reduce && _pressed) ? 0.985 : 1,
        duration: AppMotion.fast,
        curve: AppMotion.standardCurve,
        child: widget.child,
      ),
    );
  }
}

/// Concentric radar rings pulsing around a central emblem.
class RadarPulse extends StatefulWidget {
  const RadarPulse({
    required this.color,
    required this.child,
    this.size = 180,
    super.key,
  });

  final Color color;
  final Widget child;
  final double size;

  @override
  State<RadarPulse> createState() => _RadarPulseState();
}

class _RadarPulseState extends State<RadarPulse>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool animate = AppMotion.shouldAnimateAmbient(context);
    if (animate && _controller == null) {
      final AnimationController controller = AnimationController(
        vsync: this,
        duration: AppMotion.radar,
      );
      unawaited(controller.repeat());
      _controller = controller;
    } else if (!animate && _controller != null) {
      _controller?.dispose();
      _controller = null;
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AnimationController? controller = _controller;
    if (controller == null) {
      return SizedBox.square(
        dimension: widget.size,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            _ring(widget.size, 0.18),
            _ring(widget.size * 0.72, 0.32),
            widget.child,
          ],
        ),
      );
    }

    return SizedBox.square(
      dimension: widget.size,
      child: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, Widget? child) {
          final double t1 = controller.value;
          final double t2 = (controller.value + 0.5) % 1.0;
          return Stack(
            alignment: Alignment.center,
            children: <Widget>[_pulseRing(t1), _pulseRing(t2), child!],
          );
        },
        child: widget.child,
      ),
    );
  }

  Widget _ring(double diameter, double opacity) => Container(
    width: diameter,
    height: diameter,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: widget.color.withValues(alpha: opacity)),
    ),
  );

  Widget _pulseRing(double t) {
    final double curved = Curves.easeOut.transform(t);
    final double diameter = widget.size * (0.45 + 0.55 * curved);
    final double opacity = (1.0 - curved) * 0.42;
    return _ring(diameter, opacity);
  }
}

/// Progress bar that interpolates smoothly between byte updates.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    required this.value,
    this.minHeight = 8,
    super.key,
  });

  final double? value;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final double? target = value;
    if (target == null || MediaQuery.disableAnimationsOf(context)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppRadii.full),
        child: LinearProgressIndicator(value: target, minHeight: minHeight),
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: target),
      duration: AppMotion.normal,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double v, _) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(AppRadii.full),
          child: LinearProgressIndicator(value: v, minHeight: minHeight),
        );
      },
    );
  }
}

/// Draws a dashed rounded rectangle border around [child].
class DashedBorderBox extends StatelessWidget {
  const DashedBorderBox({
    required this.color,
    required this.radius,
    required this.child,
    super.key,
  });

  final Color color;
  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRectPainter(color: color, radius: radius),
      child: child,
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final RRect rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final Path fullPath = Path()..addRRect(rrect);

    const double dash = 6;
    const double gap = 6;
    for (final metric in fullPath.computeMetrics()) {
      double dist = 0;
      while (dist < metric.length) {
        final double next = (dist + dash).clamp(0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
