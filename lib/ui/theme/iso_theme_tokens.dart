import 'package:material_ui/material_ui.dart';

/// Spacing constants extracted from `design/mockups/06_approved_minimal_fit.html`.
abstract final class IsoSpacing {
  static const double xxs = 4;
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 10;
  static const double lg = 12;
  static const double xl = 16;
  static const double xxl = 20;
}

/// Border radii extracted from `design/mockups/06_approved_minimal_fit.html`.
abstract final class IsoRadii {
  static const double badge = 999;
  static const double chip = 8;
  static const double track = 10;
  static const double field = 12;
  static const double button = 14;
  static const double panel = 16;
  static const double pill = 18;
}

/// Typography helpers enforcing tabular numerals across all engineering values.
abstract final class IsoTypography {
  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static const String monoFamily = 'monospace';

  static TextStyle brandTag(Color color) => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.54, // 0.14em at 11px
    color: color,
  );

  static TextStyle fitBadge(Color color) =>
      TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color);

  static TextStyle fieldLabel(Color color) => TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.8, // 0.08em at 10px
    color: color,
  );

  static TextStyle nominalInput(Color color) => TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle classTrigger(Color color) => TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle mono(
    Color color, {
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w500,
  }) => TextStyle(
    fontFamily: monoFamily,
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle camValue(Color color) => TextStyle(
    fontSize: 23,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.46, // -0.02em at 23px
    height: 1.15,
    color: color,
    fontFeatures: tabularFeatures,
  );

  static TextStyle buttonLabel(Color color) => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.13,
    color: color,
  );
}

/// Approved Gate 2 color tokens for Monolith Dark and Alabaster Light themes.
///
/// Exact values extracted from `design/mockups/06_approved_minimal_fit.html`.
@immutable
class IsoThemeTokens extends ThemeExtension<IsoThemeTokens> {
  const IsoThemeTokens({
    required this.pageBg,
    required this.surfaceCanvas,
    required this.surfaceElevated,
    required this.surfaceRecessed,
    required this.surfaceDiagram,
    required this.surfaceHover,
    required this.borderHairline,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentHole,
    required this.accentHoleFill,
    required this.accentIndicator,
    required this.accentMean,
    required this.fitClearance,
    required this.fitClearanceBg,
    required this.fitClearanceFill,
    required this.fitTransition,
    required this.fitTransitionBg,
    required this.fitTransitionFill,
    required this.fitInterference,
    required this.fitInterferenceBg,
    required this.fitInterferenceFill,
    required this.btnPrimaryBg,
    required this.btnPrimaryFg,
    required this.btnPrimaryHover,
    required this.hatchStroke,
    required this.bodyStroke,
    required this.axisStroke,
    required this.rulerTick,
    required this.rulerMajor,
    required this.chipSelectedHoleFg,
    required this.isDark,
  });

  final Color pageBg;
  final Color surfaceCanvas;
  final Color surfaceElevated;
  final Color surfaceRecessed;
  final Color surfaceDiagram;
  final Color surfaceHover;
  final Color borderHairline;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;

  final Color accentHole;
  final Color accentHoleFill;
  final Color accentIndicator;
  final Color accentMean;

  final Color fitClearance;
  final Color fitClearanceBg;
  final Color fitClearanceFill;

  final Color fitTransition;
  final Color fitTransitionBg;
  final Color fitTransitionFill;

  final Color fitInterference;
  final Color fitInterferenceBg;
  final Color fitInterferenceFill;

  final Color btnPrimaryBg;
  final Color btnPrimaryFg;
  final Color btnPrimaryHover;

  final Color hatchStroke;
  final Color bodyStroke;
  final Color axisStroke;
  final Color rulerTick;
  final Color rulerMajor;
  final Color chipSelectedHoleFg;
  final bool isDark;

  /// Monolith Dark palette (default).
  static const IsoThemeTokens dark = IsoThemeTokens(
    pageBg: Color(0xFF09090B),
    surfaceCanvas: Color(0xFF111113),
    surfaceElevated: Color(0xFF18181B),
    surfaceRecessed: Color(0xFF141417),
    surfaceDiagram: Color(0xFF151518),
    surfaceHover: Color(0xFF222227),
    borderHairline: Color(0xFF26262B),
    borderStrong: Color(0xFF34343C),
    textPrimary: Color(0xFFF4F4F5),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF71717A),
    accentHole: Color(0xFF60A5FA),
    accentHoleFill: Color.fromRGBO(96, 165, 250, 0.22),
    accentIndicator: Color(0xFF60A5FA),
    accentMean: Color(0xFFF4F4F5),
    fitClearance: Color(0xFF4ADE80),
    fitClearanceBg: Color(0xFF13291E),
    fitClearanceFill: Color.fromRGBO(74, 222, 128, 0.18),
    fitTransition: Color(0xFFFBBF24),
    fitTransitionBg: Color(0xFF2B2212),
    fitTransitionFill: Color.fromRGBO(251, 191, 36, 0.18),
    fitInterference: Color(0xFFF87171),
    fitInterferenceBg: Color(0xFF2E1618),
    fitInterferenceFill: Color.fromRGBO(248, 113, 113, 0.20),
    btnPrimaryBg: Color(0xFFF4F4F5),
    btnPrimaryFg: Color(0xFF111113),
    btnPrimaryHover: Color(0xFFFFFFFF),
    hatchStroke: Color.fromRGBO(255, 255, 255, 0.11),
    bodyStroke: Color.fromRGBO(255, 255, 255, 0.18),
    axisStroke: Color(0xFF52525B),
    rulerTick: Color(0xFF52525B),
    rulerMajor: Color(0xFFA1A1AA),
    chipSelectedHoleFg: Color(0xFF09090B),
    isDark: true,
  );

  /// Alabaster Light palette.
  static const IsoThemeTokens light = IsoThemeTokens(
    pageBg: Color(0xFFECEAE3),
    surfaceCanvas: Color(0xFFF7F6F2),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceRecessed: Color(0xFFEFECE5),
    surfaceDiagram: Color(0xFFFBFBF9),
    surfaceHover: Color(0xFFF2EFE8),
    borderHairline: Color(0xFFE4E1D9),
    borderStrong: Color(0xFFCFCBC0),
    textPrimary: Color(0xFF18181B),
    textSecondary: Color(0xFF52525B),
    textMuted: Color(0xFF8A877F),
    accentHole: Color(0xFF2B547E),
    accentHoleFill: Color.fromRGBO(43, 84, 126, 0.14),
    accentIndicator: Color(0xFFD95326),
    accentMean: Color(0xFFD95326),
    fitClearance: Color(0xFF1F6E54),
    fitClearanceBg: Color(0xFFE6F4EE),
    fitClearanceFill: Color.fromRGBO(31, 110, 84, 0.13),
    fitTransition: Color(0xFFB45309),
    fitTransitionBg: Color(0xFFFEF3C7),
    fitTransitionFill: Color.fromRGBO(180, 83, 9, 0.13),
    fitInterference: Color(0xFFC63D2F),
    fitInterferenceBg: Color(0xFFFDECEC),
    fitInterferenceFill: Color.fromRGBO(198, 61, 47, 0.14),
    btnPrimaryBg: Color(0xFF18181B),
    btnPrimaryFg: Color(0xFFFFFFFF),
    btnPrimaryHover: Color(0xFFD95326),
    hatchStroke: Color.fromRGBO(24, 24, 27, 0.10),
    bodyStroke: Color.fromRGBO(24, 24, 27, 0.18),
    axisStroke: Color(0xFFA19E95),
    rulerTick: Color(0xFFBDB8AC),
    rulerMajor: Color(0xFF52525B),
    chipSelectedHoleFg: Color(0xFFFFFFFF),
    isDark: false,
  );

  @override
  IsoThemeTokens copyWith({
    Color? pageBg,
    Color? surfaceCanvas,
    Color? surfaceElevated,
    Color? surfaceRecessed,
    Color? surfaceDiagram,
    Color? surfaceHover,
    Color? borderHairline,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accentHole,
    Color? accentHoleFill,
    Color? accentIndicator,
    Color? accentMean,
    Color? fitClearance,
    Color? fitClearanceBg,
    Color? fitClearanceFill,
    Color? fitTransition,
    Color? fitTransitionBg,
    Color? fitTransitionFill,
    Color? fitInterference,
    Color? fitInterferenceBg,
    Color? fitInterferenceFill,
    Color? btnPrimaryBg,
    Color? btnPrimaryFg,
    Color? btnPrimaryHover,
    Color? hatchStroke,
    Color? bodyStroke,
    Color? axisStroke,
    Color? rulerTick,
    Color? rulerMajor,
    Color? chipSelectedHoleFg,
    bool? isDark,
  }) => IsoThemeTokens(
    pageBg: pageBg ?? this.pageBg,
    surfaceCanvas: surfaceCanvas ?? this.surfaceCanvas,
    surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    surfaceRecessed: surfaceRecessed ?? this.surfaceRecessed,
    surfaceDiagram: surfaceDiagram ?? this.surfaceDiagram,
    surfaceHover: surfaceHover ?? this.surfaceHover,
    borderHairline: borderHairline ?? this.borderHairline,
    borderStrong: borderStrong ?? this.borderStrong,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textMuted: textMuted ?? this.textMuted,
    accentHole: accentHole ?? this.accentHole,
    accentHoleFill: accentHoleFill ?? this.accentHoleFill,
    accentIndicator: accentIndicator ?? this.accentIndicator,
    accentMean: accentMean ?? this.accentMean,
    fitClearance: fitClearance ?? this.fitClearance,
    fitClearanceBg: fitClearanceBg ?? this.fitClearanceBg,
    fitClearanceFill: fitClearanceFill ?? this.fitClearanceFill,
    fitTransition: fitTransition ?? this.fitTransition,
    fitTransitionBg: fitTransitionBg ?? this.fitTransitionBg,
    fitTransitionFill: fitTransitionFill ?? this.fitTransitionFill,
    fitInterference: fitInterference ?? this.fitInterference,
    fitInterferenceBg: fitInterferenceBg ?? this.fitInterferenceBg,
    fitInterferenceFill: fitInterferenceFill ?? this.fitInterferenceFill,
    btnPrimaryBg: btnPrimaryBg ?? this.btnPrimaryBg,
    btnPrimaryFg: btnPrimaryFg ?? this.btnPrimaryFg,
    btnPrimaryHover: btnPrimaryHover ?? this.btnPrimaryHover,
    hatchStroke: hatchStroke ?? this.hatchStroke,
    bodyStroke: bodyStroke ?? this.bodyStroke,
    axisStroke: axisStroke ?? this.axisStroke,
    rulerTick: rulerTick ?? this.rulerTick,
    rulerMajor: rulerMajor ?? this.rulerMajor,
    chipSelectedHoleFg: chipSelectedHoleFg ?? this.chipSelectedHoleFg,
    isDark: isDark ?? this.isDark,
  );

  @override
  IsoThemeTokens lerp(
    covariant ThemeExtension<IsoThemeTokens>? other,
    double t,
  ) {
    if (other is! IsoThemeTokens) {
      return this;
    }
    return IsoThemeTokens(
      pageBg: Color.lerp(pageBg, other.pageBg, t)!,
      surfaceCanvas: Color.lerp(surfaceCanvas, other.surfaceCanvas, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceRecessed: Color.lerp(surfaceRecessed, other.surfaceRecessed, t)!,
      surfaceDiagram: Color.lerp(surfaceDiagram, other.surfaceDiagram, t)!,
      surfaceHover: Color.lerp(surfaceHover, other.surfaceHover, t)!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accentHole: Color.lerp(accentHole, other.accentHole, t)!,
      accentHoleFill: Color.lerp(accentHoleFill, other.accentHoleFill, t)!,
      accentIndicator: Color.lerp(accentIndicator, other.accentIndicator, t)!,
      accentMean: Color.lerp(accentMean, other.accentMean, t)!,
      fitClearance: Color.lerp(fitClearance, other.fitClearance, t)!,
      fitClearanceBg: Color.lerp(fitClearanceBg, other.fitClearanceBg, t)!,
      fitClearanceFill: Color.lerp(
        fitClearanceFill,
        other.fitClearanceFill,
        t,
      )!,
      fitTransition: Color.lerp(fitTransition, other.fitTransition, t)!,
      fitTransitionBg: Color.lerp(fitTransitionBg, other.fitTransitionBg, t)!,
      fitTransitionFill: Color.lerp(
        fitTransitionFill,
        other.fitTransitionFill,
        t,
      )!,
      fitInterference: Color.lerp(fitInterference, other.fitInterference, t)!,
      fitInterferenceBg: Color.lerp(
        fitInterferenceBg,
        other.fitInterferenceBg,
        t,
      )!,
      fitInterferenceFill: Color.lerp(
        fitInterferenceFill,
        other.fitInterferenceFill,
        t,
      )!,
      btnPrimaryBg: Color.lerp(btnPrimaryBg, other.btnPrimaryBg, t)!,
      btnPrimaryFg: Color.lerp(btnPrimaryFg, other.btnPrimaryFg, t)!,
      btnPrimaryHover: Color.lerp(btnPrimaryHover, other.btnPrimaryHover, t)!,
      hatchStroke: Color.lerp(hatchStroke, other.hatchStroke, t)!,
      bodyStroke: Color.lerp(bodyStroke, other.bodyStroke, t)!,
      axisStroke: Color.lerp(axisStroke, other.axisStroke, t)!,
      rulerTick: Color.lerp(rulerTick, other.rulerTick, t)!,
      rulerMajor: Color.lerp(rulerMajor, other.rulerMajor, t)!,
      chipSelectedHoleFg: Color.lerp(
        chipSelectedHoleFg,
        other.chipSelectedHoleFg,
        t,
      )!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Convenience accessor for [IsoThemeTokens] on [BuildContext].
extension IsoThemeContext on BuildContext {
  IsoThemeTokens get isoTokens =>
      Theme.of(this).extension<IsoThemeTokens>() ?? IsoThemeTokens.dark;
}
