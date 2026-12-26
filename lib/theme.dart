import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models/partition_info.dart';

/// The visual language of CoreLens: HyperOS 4 "Soft Light Glass" interpreted
/// for Flutter. Ambient pastel light is blurred through every glass surface,
/// while soft prismatic borders imitate light refracting at the glass edge.
class CorePalette {
  final Brightness brightness;
  final List<Color> scene;
  final Color orbBlue;
  final Color orbViolet;
  final Color orbPeach;
  final Color orbMint;
  final double orbAlpha;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentAlt;
  final List<Color> accentGradient;
  final Color good;
  final Color warning;
  final Color critical;
  final Color glassA;
  final Color glassB;
  final Color glassDenseA;
  final Color glassDenseB;
  final List<Color> glassBorder;
  final Color shadow;
  final Color track;
  final Color divider;
  final Color chip;
  final Color chipBorder;
  final Color sheetBarrier;
  final Color snack;
  final Color snackText;
  final Color codeBackground;

  const CorePalette({
    required this.brightness,
    required this.scene,
    required this.orbBlue,
    required this.orbViolet,
    required this.orbPeach,
    required this.orbMint,
    required this.orbAlpha,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentAlt,
    required this.accentGradient,
    required this.good,
    required this.warning,
    required this.critical,
    required this.glassA,
    required this.glassB,
    required this.glassDenseA,
    required this.glassDenseB,
    required this.glassBorder,
    required this.shadow,
    required this.track,
    required this.divider,
    required this.chip,
    required this.chipBorder,
    required this.sheetBarrier,
    required this.snack,
    required this.snackText,
    required this.codeBackground,
  });

  bool get isDark => brightness == Brightness.dark;

  static const CorePalette light = CorePalette(
    brightness: Brightness.light,
    scene: <Color>[
      Color(0xFFEAF3FF),
      Color(0xFFF3EEFF),
      Color(0xFFFFF2E8),
      Color(0xFFEFFBF7),
    ],
    orbBlue: Color(0xFF7FB6FF),
    orbViolet: Color(0xFFC4A5FF),
    orbPeach: Color(0xFFFFC59F),
    orbMint: Color(0xFFA7EBDD),
    orbAlpha: 0.56,
    textPrimary: Color(0xFF12182B),
    textSecondary: Color(0xFF4F5975),
    textTertiary: Color(0xFF7E88A1),
    accent: Color(0xFF5679FF),
    accentAlt: Color(0xFF9B6CFF),
    accentGradient: <Color>[Color(0xFF587BFF), Color(0xFF9B6CFF)],
    good: Color(0xFF0D9968),
    warning: Color(0xFFD17A0A),
    critical: Color(0xFFD93B48),
    glassA: Color(0x9CFFFFFF),
    glassB: Color(0x4AFFFFFF),
    glassDenseA: Color(0xC7FFFFFF),
    glassDenseB: Color(0x9CFFFFFF),
    glassBorder: <Color>[Color(0xFAFFFFFF), Color(0x5CFFFFFF), Color(0x4D7B8CFF)],
    shadow: Color(0x2B5368A0),
    track: Color(0x1512182B),
    divider: Color(0x1112182B),
    chip: Color(0x85FFFFFF),
    chipBorder: Color(0xA6FFFFFF),
    sheetBarrier: Color(0x4512182B),
    snack: Color(0xED141D36),
    snackText: Color(0xFFF7F9FF),
    codeBackground: Color(0x0D12182B),
  );

  static const CorePalette dark = CorePalette(
    brightness: Brightness.dark,
    scene: <Color>[
      Color(0xFF060A17),
      Color(0xFF0C1226),
      Color(0xFF170F27),
      Color(0xFF0E1A2A),
    ],
    orbBlue: Color(0xFF2F5BFF),
    orbViolet: Color(0xFF7840FF),
    orbPeach: Color(0xFFC85576),
    orbMint: Color(0xFF158D85),
    orbAlpha: 0.50,
    textPrimary: Color(0xFFF5F7FF),
    textSecondary: Color(0xFFAAB4CD),
    textTertiary: Color(0xFF7C88A5),
    accent: Color(0xFF7E9DFF),
    accentAlt: Color(0xFFB790FF),
    accentGradient: <Color>[Color(0xFF6B8CFF), Color(0xFFB48DFF)],
    good: Color(0xFF3DD69B),
    warning: Color(0xFFFFB454),
    critical: Color(0xFFFF6B78),
    glassA: Color(0x24FFFFFF),
    glassB: Color(0x0FFFFFFF),
    glassDenseA: Color(0x1FFFFFFF),
    glassDenseB: Color(0x12FFFFFF),
    glassBorder: <Color>[Color(0x52FFFFFF), Color(0x1FFFFFFF), Color(0x4D9B6CFF)],
    shadow: Color(0x66000000),
    track: Color(0x24FFFFFF),
    divider: Color(0x14FFFFFF),
    chip: Color(0x17FFFFFF),
    chipBorder: Color(0x2EFFFFFF),
    sheetBarrier: Color(0xA6000000),
    snack: Color(0xF2EEF2FF),
    snackText: Color(0xFF111827),
    codeBackground: Color(0x14FFFFFF),
  );

  static CorePalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

final List<FontFeature> kTabularFigures = <FontFeature>[
  FontFeature.tabularFigures(),
];

/// Shared type ramp. Styles intentionally omit a font family so the device's
/// default font (MiSans on HyperOS) is used for Latin and CJK text.
class CoreType {
  CoreType._();

  static TextStyle pageTitle(CorePalette p) => TextStyle(
        color: p.textPrimary,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
        height: 1.14,
      );

  static TextStyle pageSubtitle(CorePalette p) => TextStyle(
        color: p.textSecondary,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.55,
      );

  static TextStyle eyebrow(CorePalette p) => TextStyle(
        color: p.accent,
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.9,
        height: 1.2,
      );

  static TextStyle sectionTitle(CorePalette p) => TextStyle(
        color: p.textPrimary,
        fontSize: 18.5,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.35,
        height: 1.25,
      );

  static TextStyle cardTitle(CorePalette p) => TextStyle(
        color: p.textPrimary,
        fontSize: 16.5,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        height: 1.25,
      );

  static TextStyle body(CorePalette p, {Color? color}) => TextStyle(
        color: color ?? p.textSecondary,
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
        height: 1.55,
      );

  static TextStyle caption(CorePalette p, {Color? color}) => TextStyle(
        color: color ?? p.textTertiary,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.45,
      );

  static TextStyle label(CorePalette p, {Color? color}) => TextStyle(
        color: color ?? p.textSecondary,
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.15,
        height: 1.25,
      );

  static TextStyle value(CorePalette p, {bool strong = false}) => TextStyle(
        color: p.textPrimary,
        fontSize: strong ? 15 : 13.5,
        fontWeight: strong ? FontWeight.w700 : FontWeight.w600,
        height: 1.4,
        fontFeatures: kTabularFigures,
      );

  static TextStyle mono(
    CorePalette p, {
    double size = 12.5,
    Color? color,
    FontWeight weight = FontWeight.w500,
  }) =>
      TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: const <String>['Roboto Mono', 'Noto Sans Mono'],
        color: color ?? p.textSecondary,
        fontSize: size,
        fontWeight: weight,
        height: 1.4,
        fontFeatures: kTabularFigures,
      );

  static TextStyle displayNumber(CorePalette p, {double size = 30}) =>
      TextStyle(
        color: p.textPrimary,
        fontSize: size,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        height: 1.05,
        fontFeatures: kTabularFigures,
      );
}

Color healthColor(CorePalette p, PartitionHealth health) {
  switch (health) {
    case PartitionHealth.good:
      return p.good;
    case PartitionHealth.warning:
      return p.warning;
    case PartitionHealth.critical:
      return p.critical;
  }
}

class CoreTheme {
  CoreTheme._();

  static ThemeData light() => _build(CorePalette.light);

  static ThemeData dark() => _build(CorePalette.dark);

  static ThemeData _build(CorePalette p) {
    final scheme = ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: p.brightness,
    ).copyWith(
      primary: p.accent,
      onPrimary: Colors.white,
      secondary: p.accentAlt,
      surface: p.isDark ? const Color(0xFF101629) : Colors.white,
      onSurface: p.textPrimary,
      error: p.critical,
      outline: p.divider,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      dividerColor: p.divider,
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.accent,
        selectionColor: p.accent.withValues(alpha: 0.25),
        selectionHandleColor: p.accent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.snack,
        contentTextStyle: TextStyle(
          color: p.snackText,
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(18, 0, 18, 104),
        showCloseIcon: false,
        actionTextColor: p.accentAlt,
      ),
    );
  }
}

SystemUiOverlayStyle overlayStyleFor(CorePalette p) {
  final iconBrightness =
      p.isDark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: iconBrightness,
    statusBarBrightness: p.brightness,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: iconBrightness,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  );
}
