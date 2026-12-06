import 'package:material_ui/material_ui.dart';

import 'iso_theme_tokens.dart';

/// Builds Material [ThemeData] configured with approved Gate 2 design tokens.
abstract final class IsoTheme {
  static ThemeData dark() => _build(IsoThemeTokens.dark, Brightness.dark);

  static ThemeData light() => _build(IsoThemeTokens.light, Brightness.light);

  static ThemeData _build(IsoThemeTokens tokens, Brightness brightness) {
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accentIndicator,
      onPrimary: tokens.btnPrimaryFg,
      secondary: tokens.accentHole,
      onSecondary: tokens.chipSelectedHoleFg,
      error: tokens.fitInterference,
      onError: tokens.surfaceCanvas,
      surface: tokens.surfaceCanvas,
      onSurface: tokens.textPrimary,
      outline: tokens.borderHairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.surfaceCanvas,
      dividerColor: tokens.borderHairline,
      snackBarTheme: SnackBarThemeData(
        backgroundColor: tokens.textPrimary,
        contentTextStyle: IsoTypography.mono(
          tokens.surfaceCanvas,
          fontSize: 11.5,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      extensions: <ThemeExtension<dynamic>>[tokens],
    );
  }
}
