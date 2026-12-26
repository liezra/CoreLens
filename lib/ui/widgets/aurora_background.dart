import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Ambient, slowly drifting pastel light. Glass cards above this layer blur
/// and tint whatever drifts behind them, giving the material its ambient,
/// color-aware character.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 34),
  )..repeat();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _orb({
    required Color color,
    required double size,
    required double opacity,
  }) {
    return RepaintBoundary(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[
              color.withValues(alpha: opacity),
              color.withValues(alpha: opacity * 0.55),
              color.withValues(alpha: 0),
            ],
            stops: const <double>[0, 0.46, 1],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: p.scene,
              stops: const <double>[0, 0.34, 0.7, 1],
            ),
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            Widget positionedOrb({
              required double left,
              required double top,
              required double amplitudeX,
              required double amplitudeY,
              required double phase,
              required double size,
              required Color color,
              required double opacity,
            }) {
              return Positioned(
                left: left,
                top: top,
                child: _FloatingOrb(
                  animation: _controller,
                  amplitudeX: amplitudeX,
                  amplitudeY: amplitudeY,
                  phase: phase,
                  child: _orb(color: color, size: size, opacity: opacity),
                ),
              );
            }

            return Stack(
              clipBehavior: Clip.hardEdge,
              children: <Widget>[
                positionedOrb(
                  left: -w * 0.42,
                  top: -h * 0.14,
                  amplitudeX: w * 0.14,
                  amplitudeY: h * 0.06,
                  phase: 0.1,
                  size: w * 1.28,
                  color: p.orbBlue,
                  opacity: p.orbAlpha,
                ),
                positionedOrb(
                  left: w * 0.42,
                  top: -h * 0.05,
                  amplitudeX: w * 0.10,
                  amplitudeY: h * 0.09,
                  phase: 1.8,
                  size: w * 1.08,
                  color: p.orbViolet,
                  opacity: p.orbAlpha * 0.96,
                ),
                positionedOrb(
                  left: -w * 0.36,
                  top: h * 0.50,
                  amplitudeX: w * 0.11,
                  amplitudeY: h * 0.06,
                  phase: 3.4,
                  size: w * 1.35,
                  color: p.orbPeach,
                  opacity: p.orbAlpha * 0.86,
                ),
                positionedOrb(
                  left: w * 0.54,
                  top: h * 0.53,
                  amplitudeX: w * 0.08,
                  amplitudeY: h * 0.08,
                  phase: 5.0,
                  size: w * 0.80,
                  color: p.orbMint,
                  opacity: p.orbAlpha * 0.80,
                ),
              ],
            );
          },
        ),
        // A soft veil keeps the top bar legible over the moving light.
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                p.isDark
                    ? Colors.black.withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.20),
                Colors.transparent,
                Colors.transparent,
              ],
              stops: const <double>[0, 0.30, 1],
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _FloatingOrb extends StatelessWidget {
  const _FloatingOrb({
    required this.animation,
    required this.amplitudeX,
    required this.amplitudeY,
    required this.phase,
    required this.child,
  });

  final Animation<double> animation;
  final double amplitudeX;
  final double amplitudeY;
  final double phase;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final angle = animation.value * math.pi * 2 + phase;
        return Transform.translate(
          offset: Offset(
            amplitudeX * math.sin(angle),
            amplitudeY * math.cos(angle + 0.8),
          ),
          child: child,
        );
      },
    );
  }
}
