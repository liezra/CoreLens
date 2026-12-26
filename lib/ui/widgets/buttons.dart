import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import 'glass.dart';

class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.expanded = true,
    this.height = 50,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expanded;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final enabled = onPressed != null && !loading;
    final colors = enabled
        ? p.accentGradient
        : <Color>[
            p.accent.withValues(alpha: 0.28),
            p.accentAlt.withValues(alpha: 0.28),
          ];
    return Pressable(
      onTap: enabled ? onPressed : null,
      haptic: true,
      scale: 0.975,
      semanticLabel: label,
      child: AnimatedOpacity(
        opacity: enabled || loading ? 1 : 0.65,
        duration: const Duration(milliseconds: 160),
        child: Container(
          height: height,
          width: expanded ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: expanded ? 20 : 24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            boxShadow: enabled
                ? <BoxShadow>[
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.30),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                      spreadRadius: -8,
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                      backgroundColor: Color(0x40FFFFFF),
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (icon != null) ...<Widget>[
                        Icon(icon, size: 18, color: Colors.white),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.2,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.expanded = true,
    this.height = 46,
    this.color,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expanded;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final foreground = color ?? p.textPrimary;
    return Pressable(
      onTap: onPressed,
      haptic: true,
      scale: 0.975,
      semanticLabel: label,
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Container(
          height: height,
          width: expanded ? double.infinity : null,
          padding: EdgeInsets.symmetric(horizontal: expanded ? 18 : 20),
          decoration: BoxDecoration(
            color: p.chip,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.chipBorder, width: 1),
          ),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Icon(icon, size: 17, color: foreground),
                  const SizedBox(width: 7),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RefreshButton extends StatefulWidget {
  const RefreshButton({
    super.key,
    required this.loading,
    required this.onRefresh,
  });

  final bool loading;
  final VoidCallback onRefresh;

  @override
  State<RefreshButton> createState() => _RefreshButtonState();
}

class _RefreshButtonState extends State<RefreshButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    if (widget.loading) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant RefreshButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.loading && !oldWidget.loading) {
      _controller.repeat();
    } else if (!widget.loading && oldWidget.loading) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      onTap: widget.loading ? null : widget.onRefresh,
      semanticLabel: '刷新当前页面',
      child: RotationTransition(
        turns: _controller,
        child: const Icon(Icons.refresh_rounded),
      ),
    );
  }
}

class GlassBackButton extends StatelessWidget {
  const GlassBackButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GlassIconButton(
      size: 42,
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      semanticLabel: '返回',
      child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
    );
  }
}
