import 'package:material_ui/material_ui.dart';

/// CoreLens brand mark: a glass lens floating on a soft blue-violet-peach tile.
class CoreLensMark extends StatelessWidget {
  const CoreLensMark({
    super.key,
    this.size = 36,
    this.shadow = true,
  });

  final double size;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.30),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF5A7CFF),
            Color(0xFF8C6DFF),
            Color(0xFFF1A57D),
          ],
          stops: <double>[0, 0.56, 1],
        ),
        boxShadow: shadow
            ? <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF5A7CFF).withValues(alpha: 0.36),
                  blurRadius: size * 0.42,
                  offset: Offset(0, size * 0.18),
                  spreadRadius: -size * 0.12,
                ),
              ]
            : null,
      ),
      child: CustomPaint(
        painter: _CoreLensMarkPainter(),
        size: Size.square(size),
      ),
    );
  }
}

class _CoreLensMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final center = Offset(w / 2, w / 2);
    const white = Color(0xFFFFFFFF);

    // Soft inner glow.
    canvas.drawCircle(
      center,
      w * 0.31,
      Paint()
        ..color = white.withValues(alpha: 0.20)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.10),
    );

    // Main glass ring.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.066
      ..color = white.withValues(alpha: 0.96);
    canvas.drawCircle(center, w * 0.27, ring);

    // A bright arc on the upper-left edge reads as light catching the rim.
    final rimGlint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.024
      ..strokeCap = StrokeCap.round
      ..color = white.withValues(alpha: 0.92);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: w * 0.27),
      -2.78,
      0.9,
      false,
      rimGlint,
    );

    // Inner aperture ring.
    final innerRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..color = white.withValues(alpha: 0.40);
    canvas.drawCircle(center, w * 0.148, innerRing);

    // Lens core.
    final corePaint = Paint()
      ..shader = const RadialGradient(
        colors: <Color>[Color(0xFFFFFFFF), Color(0xD9FFFFFF)],
      ).createShader(Rect.fromCircle(center: center, radius: w * 0.072));
    canvas.drawCircle(center, w * 0.072, corePaint);

    // Refraction sparkle.
    canvas.drawCircle(
      Offset(w * 0.34, w * 0.33),
      w * 0.024,
      Paint()..color = white.withValues(alpha: 0.90),
    );
  }

  @override
  bool shouldRepaint(covariant _CoreLensMarkPainter oldDelegate) => false;
}
