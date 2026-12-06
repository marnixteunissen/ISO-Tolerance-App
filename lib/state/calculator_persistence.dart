import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/iso286/iso286.dart';

/// Persisted snapshot of the calculator inputs and display preferences.
@immutable
final class PersistedCalculatorSnapshot {
  const PersistedCalculatorSnapshot({
    required this.nominalMm,
    required this.holeClass,
    required this.shaftClass,
    required this.themeMode,
    required this.showHatching,
  });

  final double nominalMm;
  final HoleToleranceClass? holeClass;
  final ShaftToleranceClass? shaftClass;
  final ThemeMode themeMode;
  final bool showHatching;
}

/// Handles reading and writing calculator preferences via [SharedPreferences].
///
/// On first-ever launch with no saved state, initializes to `Ø25 H7/g6`
/// per `SPEC.md` and `.agents/skills/flutter-ui-gate/SKILL.md`.
final class CalculatorPersistence {
  const CalculatorPersistence(this._prefs);

  final SharedPreferences _prefs;

  static const String nominalMmKey = 'iso_calc_nominal_mm';
  static const String holeClassKey = 'iso_calc_hole_class';
  static const String shaftClassKey = 'iso_calc_shaft_class';
  static const String themeModeKey = 'iso_calc_theme_mode';
  static const String showHatchingKey = 'iso_calc_show_hatching';

  static const double defaultNominalMm = 25.0;
  static const HoleToleranceClass defaultHoleClass = HoleToleranceClass(
    HoleDeviation.h,
    ItGrade.it7,
  );
  static const ShaftToleranceClass defaultShaftClass = ShaftToleranceClass(
    ShaftDeviation.g,
    ItGrade.it6,
  );

  /// Loads the last persisted state, falling back to `Ø25 H7/g6` on first launch.
  PersistedCalculatorSnapshot load() {
    final rawNominal = _prefs.getDouble(nominalMmKey);
    final nominalMm =
        (rawNominal != null &&
            Iso286Calculator.validateNominalDiameter(rawNominal) == null)
        ? rawNominal
        : defaultNominalMm;

    HoleToleranceClass? holeClass;
    if (_prefs.containsKey(holeClassKey)) {
      final rawHole = _prefs.getString(holeClassKey) ?? '';
      holeClass = rawHole.isEmpty
          ? null
          : (HoleToleranceClass.tryParse(rawHole) ?? defaultHoleClass);
    } else {
      holeClass = defaultHoleClass;
    }

    ShaftToleranceClass? shaftClass;
    if (_prefs.containsKey(shaftClassKey)) {
      final rawShaft = _prefs.getString(shaftClassKey) ?? '';
      shaftClass = rawShaft.isEmpty
          ? null
          : (ShaftToleranceClass.tryParse(rawShaft) ?? defaultShaftClass);
    } else {
      shaftClass = defaultShaftClass;
    }

    if (holeClass == null && shaftClass == null) {
      holeClass = defaultHoleClass;
      shaftClass = defaultShaftClass;
    }

    final rawTheme = _prefs.getString(themeModeKey);
    final themeMode = rawTheme == 'light' ? ThemeMode.light : ThemeMode.dark;

    final showHatching = _prefs.getBool(showHatchingKey) ?? true;

    return PersistedCalculatorSnapshot(
      nominalMm: nominalMm,
      holeClass: holeClass,
      shaftClass: shaftClass,
      themeMode: themeMode,
      showHatching: showHatching,
    );
  }

  /// Persists the current valid nominal diameter, hole class, and shaft class.
  Future<void> saveInputs({
    required double nominalMm,
    required HoleToleranceClass? holeClass,
    required ShaftToleranceClass? shaftClass,
  }) async {
    await _prefs.setDouble(nominalMmKey, nominalMm);
    await _prefs.setString(holeClassKey, holeClass?.designation ?? '');
    await _prefs.setString(shaftClassKey, shaftClass?.designation ?? '');
  }

  /// Persists the active theme mode (`dark` or `light`).
  Future<void> saveThemeMode(ThemeMode mode) async {
    await _prefs.setString(
      themeModeKey,
      mode == ThemeMode.light ? 'light' : 'dark',
    );
  }

  /// Persists the diagram hatching toggle.
  Future<void> saveShowHatching(bool showHatching) async {
    await _prefs.setBool(showHatchingKey, showHatching);
  }
}
