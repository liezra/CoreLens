import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import 'glass.dart';

class PageHeading extends StatelessWidget {
  const PageHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.subtitle,
    this.padding = const EdgeInsets.fromLTRB(4, 8, 4, 0),
  });

  final String eyebrow;
  final String title;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(eyebrow.toUpperCase(), style: CoreType.eyebrow(p)),
          const SizedBox(height: 8),
          Text(title, style: CoreType.pageTitle(p)),
          if (subtitle != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(subtitle!, style: CoreType.pageSubtitle(p)),
          ],
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({
    super.key,
    required this.title,
    this.trailing,
    this.padding = const EdgeInsets.symmetric(horizontal: 4),
  });

  final String title;
  final String? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Expanded(child: Text(title, style: CoreType.sectionTitle(p))),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text(
                trailing!,
                style: CoreType.caption(p),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class MetaChip extends StatelessWidget {
  const MetaChip({
    super.key,
    required this.label,
    this.icon,
    this.color,
  });

  final String label;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final foreground = color ?? p.textSecondary;
    return GlassPill(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class IconOrb extends StatelessWidget {
  const IconOrb({
    super.key,
    required this.icon,
    this.size = 44,
    this.color,
    this.gradient,
  });

  final IconData icon;
  final double size;
  final Color? color;
  final List<Color>? gradient;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final tint = color ?? p.accent;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient ??
              <Color>[
                tint.withValues(alpha: 0.22),
                (color == null ? p.accentAlt : tint)
                    .withValues(alpha: 0.13),
              ],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: p.isDark ? 0.14 : 0.62),
          width: 1,
        ),
      ),
      child: Icon(icon, size: size * 0.5, color: tint),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: 0.26), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 12.5, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontSize: 10.8,
              fontWeight: FontWeight.w800,
              height: 1.1,
              letterSpacing: 0.15,
            ),
          ),
        ],
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.label,
    required this.value,
    this.mono = false,
    this.selectable = false,
    this.valueColor,
    this.labelWidth = 92,
    this.trailing,
    this.valueStyle,
  });

  final String label;
  final String value;
  final bool mono;
  final bool selectable;
  final Color? valueColor;
  final double labelWidth;
  final Widget? trailing;
  final TextStyle? valueStyle;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    final style = valueStyle ??
        (mono
            ? CoreType.mono(p, color: valueColor ?? p.textPrimary)
            : CoreType.value(p).copyWith(color: valueColor ?? p.textPrimary));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: labelWidth,
            child: Padding(
              padding: const EdgeInsets.only(top: 1.5),
              child: Text(label, style: CoreType.caption(p)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: selectable
                ? SelectableText(value, style: style)
                : Text(value, style: style),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class InfoList extends StatelessWidget {
  const InfoList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) Divider(height: 1, thickness: 1, color: p.divider),
          children[i],
        ],
      ],
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.bottom,
    this.padding = const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? bottom;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconOrb(icon: icon, size: 58),
          const SizedBox(height: 16),
          Text(title, style: CoreType.cardTitle(p), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(message, style: CoreType.body(p), textAlign: TextAlign.center),
          if (bottom != null) ...<Widget>[
            const SizedBox(height: 18),
            bottom!,
          ],
        ],
      ),
    );
  }
}

class InlineError extends StatelessWidget {
  const InlineError({
    super.key,
    required this.message,
    this.onRetry,
    this.title = '读取失败',
    this.compact = false,
  });

  final String message;
  final VoidCallback? onRetry;
  final String title;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return GlassCard(
      blurSigma: compact ? 0 : 18,
      radius: 24,
      padding: EdgeInsets.all(compact ? 15 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              IconOrb(
                icon: Icons.error_outline_rounded,
                size: compact ? 34 : 40,
                color: p.critical,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      style: CoreType.cardTitle(p).copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 4),
                    Text(message, style: CoreType.caption(p)),
                  ],
                ),
              ),
            ],
          ),
          if (onRetry != null) ...<Widget>[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Pressable(
                onTap: onRetry,
                haptic: true,
                semanticLabel: '重试',
                child: GlassPill(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.refresh_rounded, size: 14, color: p.accent),
                      const SizedBox(width: 5),
                      Text(
                        '重试',
                        style: TextStyle(
                          color: p.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A slim warning shown when a refresh failed but stale data is still visible.
class StaleNotice extends StatelessWidget {
  const StaleNotice({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = CorePalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: p.warning.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.warning.withValues(alpha: 0.22)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.warning_amber_rounded, size: 16, color: p.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: CoreType.caption(p).copyWith(color: p.textSecondary),
            ),
          ),
          if (onRetry != null) ...<Widget>[
            const SizedBox(width: 8),
            Pressable(
              onTap: onRetry,
              haptic: true,
              semanticLabel: '重新读取',
              child: Text(
                '重试',
                style: TextStyle(
                  color: p.warning,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
