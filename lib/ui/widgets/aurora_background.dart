import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Static ambient pastel light. Glass cards above this layer blur and tint
/// whatever sits behind them, giving the material its color-aware character
/// without scheduling animation frames in the background.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.child});

  final Widget child;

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
        RepaintBoundary(
          child: Stack(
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
                  return Stack(
                    clipBehavior: Clip.hardEdge,
                    children: <Widget>[
                      Positioned(
                        left: -w * 0.42,
                        top: -h * 0.14,
                        child: _orb(
                          color: p.orbBlue,
                          size: w * 1.28,
                          opacity: p.orbAlpha,
                        ),
                      ),
                      Positioned(
                        left: w * 0.42,
                        top: -h * 0.05,
                        child: _orb(
                          color: p.orbViolet,
                          size: w * 1.08,
                          opacity: p.orbAlpha * 0.96,
                        ),
                      ),
                      Positioned(
                        left: -w * 0.36,
                        top: h * 0.50,
                        child: _orb(
                          color: p.orbPeach,
                          size: w * 1.35,
                          opacity: p.orbAlpha * 0.86,
                        ),
                      ),
                      Positioned(
                        left: w * 0.54,
                        top: h * 0.53,
                        child: _orb(
                          color: p.orbMint,
                          size: w * 0.80,
                          opacity: p.orbAlpha * 0.80,
                        ),
                      ),
                    ],
                  );
                },
              ),
              // A soft veil keeps the top bar legible over the light.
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
            ],
          ),
        ),
        child,
      ],
    );
  }
}
