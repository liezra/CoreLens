import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Shared blur radius for every frosted surface. Keeping one value allows
/// [BackdropFilter.grouped] to collapse multiple blur passes into a single
/// engine operation.
const double kGlassBlurSigma = 24;

/// A light haptic + scale wrapper used by every tappable surface.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.975,
    this.haptic = false,
    this.semanticLabel,
    this.behavior = HitTestBehavior.opaque,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final bool haptic;
  final String? semanticLabel;
  final HitTestBehavior behavior;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    final onTap = widget.onTap;
    if (onTap == null) return;
    if (widget.haptic) HapticFeedback.lightImpact();
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: widget.behavior,
        onTap: enabled ? _handleTap : null,
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: enabled ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: enabled && _pressed ? widget.scale : 1.0,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Frosted "Soft Light Glass" surface with a prismatic gradient rim.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin = EdgeInsets.zero,
    this.radius = 28,
    this.blurSigma = kGlassBlurSigma,
    this.onTap,
    this.shine = false,
    this.haptic = true,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  final double blurSigma;
  final VoidCallback? onTap;
  final bool shine;
  final bool haptic;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    assert(
      blurSigma == 0 || blurSigma == kGlassBlurSigma,
      'Use 0 for dense surfaces or kGlassBlurSigma for frosted glass.',
    );
    final backdropGroup = BackdropGroup.of(context);
    final p = CorePalette.of(context);
    final dense = blurSigma <= 0;
    final borderRadius = BorderRadius.circular(radius);
    final innerRadius = BorderRadius.circular(
      (radius - 1).clamp(0.0, radius).toDouble(),
    );
    final fill = dense
        ? <Color>[p.glassDenseA, p.glassDenseB]
        : <Color>[p.glassA, p.glassB];

    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: fill,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: <Widget>[
          Padding(padding: padding, child: child),
          if (shine) const Positioned.fill(child: _GlassSheen()),
        ],
      ),
    );

    if (dense) {
      surface = ClipRRect(borderRadius: innerRadius, child: surface);
    } else {
      final filter = ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma);
      surface = ClipRRect(
        borderRadius: innerRadius,
        child: backdropGroup == null
            ? BackdropFilter(filter: filter, child: surface)
            : BackdropFilter.grouped(filter: filter, child: surface),
      );
    }

    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.glassBorder,
          stops: const <double>[0, 0.5, 1],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: p.shadow,
            blurRadius: dense ? 24 : 34,
            offset: Offset(0, dense ? 10 : 16),
            spreadRadius: dense ? -12 : -10,
          ),
        ],
      ),
      child: Padding(padding: const EdgeInsets.all(1), child: surface),
    );

    final wrapped = Padding(padding: margin, child: card);
    if (onTap == null) return wrapped;
    return Pressable(
      onTap: onTap,
      haptic: haptic,
      semanticLabel: semanticLabel,
      scale: 0.98,
      child: wrapped,
    );
  }
}

class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    this.background,
    this.borderColor,
    this.radius = 100,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? background;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background ?? p.chip,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? p.chipBorder, width: 1),
      ),
      child: child,
    );
  }
}

class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.child,
    this.onTap,
    this.size = 44,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return GlassCard(
      radius: size / 2,
      padding: EdgeInsets.zero,
      onTap: onTap,
      haptic: true,
      semanticLabel: semanticLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: IconTheme(
            data: IconThemeData(
              color: onTap == null ? p.textTertiary : p.textPrimary,
              size: 21,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A frozen diagonal light band. It gives glass cards the same prismatic sheen
/// as the animated sweep without scheduling a repaint on every frame.
class _GlassSheen extends StatelessWidget {
  const _GlassSheen();

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final bandStrength = p.isDark ? 0.13 : 0.30;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          return Stack(
            children: <Widget>[
              Positioned(
                left: width * 0.06,
                top: -height * 0.7,
                child: Transform.rotate(
                  angle: -0.36,
                  child: Container(
                    width: width * 0.26,
                    height: height * 2.4,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: <Color>[
                          Colors.transparent,
                          Colors.white.withValues(alpha: bandStrength),
                          Colors.transparent,
                        ],
                        stops: const <double>[0.05, 0.5, 0.95],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
