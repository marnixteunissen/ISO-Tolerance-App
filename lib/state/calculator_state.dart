import 'package:material_ui/material_ui.dart';

import '../domain/iso286/iso286.dart';

/// Which inline class picker drum is currently expanded, if any.
enum ActivePicker { hole, shaft }

/// Immutable UI state for the single-screen ISO 286 calculator.
///
/// All tolerance and fit results are computed exclusively by [Iso286Calculator].
@immutable
final class CalculatorState {
  const CalculatorState({
    required this.nominalInputText,
    required this.nominalMm,
    required this.holeClass,
    required this.shaftClass,
    required this.activePicker,
    required this.showHatching,
    required this.themeMode,
    required this.fitResult,
    required this.validationError,
  });

  /// Raw text currently in `Key('nominal_input')`.
  final String nominalInputText;

  /// Parsed nominal diameter in mm, or `null` if [nominalInputText] is not a number.
  final double? nominalMm;

  /// Selected ISO 286 hole class (e.g. `H7`), or `null` in Shaft-only mode.
  final HoleToleranceClass? holeClass;

  /// Selected ISO 286 shaft class (e.g. `g6`), or `null` in Hole-only mode.
  final ShaftToleranceClass? shaftClass;

  /// Currently open inline dual-drum picker (`hole`, `shaft`, or `null`).
  final ActivePicker? activePicker;

  /// Whether cross-section hatching is rendered on the visual fit diagram.
  final bool showHatching;

  /// Active visual theme (`ThemeMode.dark` = Monolith Dark, `ThemeMode.light` = Alabaster Light).
  final ThemeMode themeMode;

  /// Latest domain calculation result from [Iso286Calculator.calculateFit].
  final Iso286Result<FitResult>? fitResult;

  /// Inline validation error message when nominal input or class combination is invalid.
  final String? validationError;

  /// Returns the valid [FitResult] when the latest calculation succeeded.
  FitResult? get validFit => fitResult?.valueOrNull;

  /// Returns `true` when an inline validation error should be shown.
  bool get hasError => validationError != null;

  CalculatorState copyWith({
    String? nominalInputText,
    double? Function()? nominalMm,
    HoleToleranceClass? Function()? holeClass,
    ShaftToleranceClass? Function()? shaftClass,
    ActivePicker? Function()? activePicker,
    bool? showHatching,
    ThemeMode? themeMode,
    Iso286Result<FitResult>? Function()? fitResult,
    String? Function()? validationError,
  }) => CalculatorState(
    nominalInputText: nominalInputText ?? this.nominalInputText,
    nominalMm: nominalMm != null ? nominalMm() : this.nominalMm,
    holeClass: holeClass != null ? holeClass() : this.holeClass,
    shaftClass: shaftClass != null ? shaftClass() : this.shaftClass,
    activePicker: activePicker != null ? activePicker() : this.activePicker,
    showHatching: showHatching ?? this.showHatching,
    themeMode: themeMode ?? this.themeMode,
    fitResult: fitResult != null ? fitResult() : this.fitResult,
    validationError: validationError != null
        ? validationError()
        : this.validationError,
  );
}
