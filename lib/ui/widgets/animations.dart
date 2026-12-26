import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../theme.dart';
import 'glass.dart';

/// Smoothly interpolates numeric readouts so live values never "jump".
class AnimatedValueText extends StatelessWidget {
  const AnimatedValueText({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.textAlign = TextAlign.start,
    this.duration = const Duration(milliseconds: 650),
    this.maxLines = 1,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle? style;
  final TextAlign textAlign;
  final Duration duration;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, animated, _) {
        return Text(
          format(animated),
          style: style,
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

/// A circular utilisation gauge with a glow that echoes HyperOS' soft light.
class UsageRing extends StatelessWidget {
  const UsageRing({
    super.key,
    required this.value,
    this.size = 112,
    this.stroke = 9,
    this.label = '占用',
    this.percentFontSize = 23,
  });

  /// Percentage in the range 0..100.
  final double value;
  final double size;
  final double stroke;
  final String label;
  final double percentFontSize;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: clamp01(value / 100)),
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              CustomPaint(
                painter: _UsageRingPainter(
                  progress: progress,
                  track: p.track,
                  colorA: p.accent,
                  colorB: p.accentAlt,
                  stroke: stroke,
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      '${(progress * 100).round()}%',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: percentFontSize,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        height: 1.0,
                        fontFeatures: kTabularFigures,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UsageRingPainter extends CustomPainter {
  const _UsageRingPainter({
    required this.progress,
    required this.track,
    required this.colorA,
    required this.colorB,
    required this.stroke,
  });

  final double progress;
  final Color track;
  final Color colorA;
  final Color colorB;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final arcRect = Rect.fromCircle(center: center, radius: radius);
    final startAngle = -math.pi / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );
    if (progress <= 0.001) return;

    final shader = SweepGradient(
      startAngle: startAngle,
      endAngle: startAngle + math.pi * 2,
      colors: <Color>[colorA, colorB, colorA],
    ).createShader(arcRect);
    final glowShader = SweepGradient(
      startAngle: startAngle,
      endAngle: startAngle + math.pi * 2,
      colors: <Color>[
        colorA.withValues(alpha: 0.45),
        colorB.withValues(alpha: 0.45),
        colorA.withValues(alpha: 0.45),
      ],
    ).createShader(arcRect);

    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 3
      ..strokeCap = StrokeCap.round
      ..shader = glowShader
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawArc(
      arcRect,
      startAngle,
      math.pi * 2 * progress,
      false,
      glow,
    );

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = shader;
    canvas.drawArc(
      arcRect,
      startAngle,
      math.pi * 2 * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _UsageRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.track != track ||
        oldDelegate.colorA != colorA ||
        oldDelegate.colorB != colorB ||
        oldDelegate.stroke != stroke;
  }
}

/// Compact utilisation history (0..100 values) for the overview hero card.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    this.height = 38,
    this.color,
  });

  final List<double> values;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    var highest = 0.0;
    for (final value in values) {
      highest = math.max(highest, value);
    }
    final top = ((highest * 1.25) / 10).ceil() * 10.0;
    final scaleTop = top.clamp(20.0, 100.0).toDouble();
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _SparklinePainter(
          values: values,
          color: color ?? p.accent,
          top: scaleTop,
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter({
    required this.values,
    required this.color,
    required this.top,
  });

  final List<double> values;
  final Color color;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    if (values.length < 2) {
      final baseline = Paint()
        ..color = color.withValues(alpha: 0.18)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(0, h - 2), Offset(w, h - 2), baseline);
      return;
    }

    final usableHeight = h - 5;
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = w * (i / (values.length - 1));
      final normalized = clamp01(values[i] / top);
      points.add(Offset(x, h - 2 - normalized * usableHeight));
    }

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final previous = points[i - 1];
      final current = points[i];
      final midX = (previous.dx + current.dx) / 2;
      path.cubicTo(
        midX,
        previous.dy,
        midX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final fill = Path.from(path)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          color.withValues(alpha: 0.26),
          color.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(fill, fillPaint);

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: 0.92);
    canvas.drawPath(path, linePaint);

    final last = points.last;
    canvas.drawCircle(
      last,
      4.6,
      Paint()..color = color.withValues(alpha: 0.18),
    );
    canvas.drawCircle(last, 2.4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) => true;
}

class AnimatedUsageBar extends StatelessWidget {
  const AnimatedUsageBar({
    super.key,
    required this.fraction,
    this.height = 7,
    this.gradient,
    this.backgroundColor,
  });

  final double fraction;
  final double height;
  final Gradient? gradient;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final radius = BorderRadius.circular(height);
    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(color: backgroundColor ?? p.track),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: clamp01(fraction)),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: value,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        gradient: gradient ??
                            LinearGradient(
                              colors: <Color>[p.accent, p.accentAlt],
                            ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Staggered entrance animation for cards and list sections.
class Reveal extends StatefulWidget {
  const Reveal({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 520),
    this.slide = 0.055,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final double slide;

  /// Convenience factory for the n-th card in a staggered group.
  factory Reveal.staggered(int index, Widget child, {Key? key}) {
    return Reveal(
      key: key,
      delay: Duration(milliseconds: 65 * index),
      child: child,
    );
  }

  @override
  State<Reveal> createState() => _RevealState();
}

class _RevealState extends State<Reveal> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _controller.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _controller.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, widget.slide),
          end: Offset.zero,
        ).animate(_curved),
        child: widget.child,
      ),
    );
  }
}

/// Lightweight skeleton card used while root data is being read.
class LoadingBlock extends StatelessWidget {
  const LoadingBlock({
    super.key,
    this.label = '正在读取…',
    this.lines = 2,
  });

  final String label;
  final int lines;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    Widget bar(double factor, {double height = 12}) {
      return FractionallySizedBox(
        widthFactor: factor,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            color: p.chip,
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      );
    }

    return GlassCard(
      blurSigma: 18,
      radius: 26,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: p.chip,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    bar(0.42, height: 14),
                    const SizedBox(height: 9),
                    bar(0.72, height: 11),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          for (var i = 0; i < lines; i++) ...<Widget>[
            bar(i.isEven ? 0.94 : 0.66),
            if (i != lines - 1) const SizedBox(height: 10),
          ],
          const SizedBox(height: 20),
          Row(
            children: <Widget>[
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2.1,
                  color: p.accent,
                  backgroundColor: p.track,
                ),
              ),
              const SizedBox(width: 10),
              Text(label, style: CoreType.caption(p)),
            ],
          ),
        ],
      ),
    );
  }
}
