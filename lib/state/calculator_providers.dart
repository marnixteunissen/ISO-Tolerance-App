import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/iso286/iso286.dart';
import 'calculator_persistence.dart';
import 'calculator_state.dart';

/// Must be overridden at the root [ProviderScope] with an initialized instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  ),
);

/// Riverpod provider managing ISO 286 calculator inputs, domain results, and persistence.
final calculatorProvider =
    NotifierProvider<CalculatorNotifier, CalculatorState>(
      CalculatorNotifier.new,
    );

/// State notifier connecting user inputs to [Iso286Calculator] and [CalculatorPersistence].
class CalculatorNotifier extends Notifier<CalculatorState> {
  static const String _rangeValidationMessage =
      'Enter a nominal diameter > 0 and ≤ 500 mm (ISO 286-2).';

  CalculatorPersistence get _persistence =>
      CalculatorPersistence(ref.read(sharedPreferencesProvider));

  @override
  CalculatorState build() {
    final snapshot = _persistence.load();
    final result = Iso286Calculator.calculateFit(
      nominalMm: snapshot.nominalMm,
      holeClass: snapshot.holeClass,
      shaftClass: snapshot.shaftClass,
    );
    return CalculatorState(
      nominalInputText: formatNominal(snapshot.nominalMm),
      nominalMm: snapshot.nominalMm,
      holeClass: snapshot.holeClass,
      shaftClass: snapshot.shaftClass,
      activePicker: null,
      showHatching: snapshot.showHatching,
      themeMode: snapshot.themeMode,
      fitResult: result,
      validationError: result.errorOrNull?.message,
    );
  }

  /// Updates the nominal diameter from free-text input.
  void setNominalText(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) {
      state = state.copyWith(
        nominalInputText: raw,
        nominalMm: () => null,
        fitResult: () => null,
        validationError: () => _rangeValidationMessage,
      );
      return;
    }

    final result = Iso286Calculator.calculateFit(
      nominalMm: parsed,
      holeClass: state.holeClass,
      shaftClass: state.shaftClass,
    );

    final errorMessage = switch (result) {
      Iso286Success<FitResult>() => null,
      Iso286Failure<FitResult>(error: InvalidNominalDiameterError()) =>
        _rangeValidationMessage,
      Iso286Failure<FitResult>(:final error) => error.message,
    };

    state = state.copyWith(
      nominalInputText: raw,
      nominalMm: () => parsed,
      fitResult: () => result,
      validationError: () => errorMessage,
    );

    if (result.isSuccess) {
      unawaited(
        _persistence.saveInputs(
          nominalMm: parsed,
          holeClass: state.holeClass,
          shaftClass: state.shaftClass,
        ),
      );
    }
  }

  /// Updates the nominal diameter from the vernier scrubber (clamped to `0.5..500 mm`).
  void setNominalFromScrubber(double rawValue) {
    final snapped = (rawValue * 2).round() / 2.0;
    final clamped = snapped.clamp(0.5, 500.0);
    setNominalText(formatNominal(clamped));
  }

  /// Sets or clears (`null` for Shaft-only mode) the hole tolerance class.
  void setHoleClass(HoleToleranceClass? holeClass) {
    if (holeClass == null && state.shaftClass == null) {
      return;
    }
    _recalculateWithClasses(holeClass: holeClass, shaftClass: state.shaftClass);
  }

  /// Sets or clears (`null` for Hole-only mode) the shaft tolerance class.
  void setShaftClass(ShaftToleranceClass? shaftClass) {
    if (shaftClass == null && state.holeClass == null) {
      return;
    }
    _recalculateWithClasses(holeClass: state.holeClass, shaftClass: shaftClass);
  }

  /// Opens or closes the inline dual-drum class picker.
  void togglePicker(ActivePicker? picker) {
    final next = state.activePicker == picker ? null : picker;
    state = state.copyWith(activePicker: () => next);
  }

  /// Toggles between Monolith Dark and Alabaster Light themes.
  void toggleTheme() {
    final next = state.themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    state = state.copyWith(themeMode: next);
    unawaited(_persistence.saveThemeMode(next));
  }

  /// Toggles cross-section hatching on the visual fit diagram.
  void toggleHatching() {
    final next = !state.showHatching;
    state = state.copyWith(showHatching: next);
    unawaited(_persistence.saveShowHatching(next));
  }

  void _recalculateWithClasses({
    required HoleToleranceClass? holeClass,
    required ShaftToleranceClass? shaftClass,
  }) {
    final nominal = state.nominalMm;
    if (nominal == null) {
      state = state.copyWith(
        holeClass: () => holeClass,
        shaftClass: () => shaftClass,
      );
      return;
    }

    final result = Iso286Calculator.calculateFit(
      nominalMm: nominal,
      holeClass: holeClass,
      shaftClass: shaftClass,
    );

    final errorMessage = switch (result) {
      Iso286Success<FitResult>() => null,
      Iso286Failure<FitResult>(error: InvalidNominalDiameterError()) =>
        _rangeValidationMessage,
      Iso286Failure<FitResult>(:final error) => error.message,
    };

    state = state.copyWith(
      holeClass: () => holeClass,
      shaftClass: () => shaftClass,
      fitResult: () => result,
      validationError: () => errorMessage,
    );

    if (result.isSuccess) {
      unawaited(
        _persistence.saveInputs(
          nominalMm: nominal,
          holeClass: holeClass,
          shaftClass: shaftClass,
        ),
      );
    }
  }
}

/// Formats a nominal diameter cleanly without unnecessary `.0` suffix (e.g. `25`, `12.5`).
String formatNominal(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  final fixed = value.toStringAsFixed(3);
  return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Formats a micrometer value with explicit sign (`+21`, `0`, `-7`, `+10.5`).
String formatMicronsSigned(double value) {
  final rounded = (value * 10).round() / 10.0;
  if (rounded == 0) {
    return '0';
  }
  final prefix = rounded > 0 ? '+' : '';
  return '$prefix${_formatMicronMagnitude(rounded)}';
}

/// Formats an unsigned micrometer magnitude (`21`, `10.5`, `0.3`).
String formatMicronsUnsigned(double value) {
  final rounded = (value.abs() * 10).round() / 10.0;
  return _formatMicronMagnitude(rounded);
}

String _formatMicronMagnitude(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(1);
}

/// Formats a millimeter dimension with fixed decimal precision.
String formatMm(double value, {int decimals = 3}) =>
    value.toStringAsFixed(decimals);

/// Formats the combined fit range readout in micrometers for the diagram header.
String formatFitRangeMicrons(CombinedFit fit) => switch (fit.fitType) {
  FitType.clearance =>
    '+${formatMicronsUnsigned(fit.minClearanceMicrons!)} to '
        '+${formatMicronsUnsigned(fit.maxClearanceMicrons!)} µm',
  FitType.interference =>
    '−${formatMicronsUnsigned(fit.minInterferenceMicrons!)} to '
        '−${formatMicronsUnsigned(fit.maxInterferenceMicrons!)} µm',
  FitType.transition =>
    '−${formatMicronsUnsigned(fit.maxInterferenceMicrons!)} / '
        '+${formatMicronsUnsigned(fit.maxClearanceMicrons!)} µm',
};

/// Formats the one-tap clipboard engineering summary string from [FitResult].
///
/// Example (Clearance):
/// `Ø25 H7/g6 | Hole: 25.000–25.021 | Shaft: 24.980–24.993 | Clearance: +0.007 to +0.041 mm`
String formatFitSummary(FitResult result) {
  final nom = formatNominal(result.nominalMm);
  final hole = result.hole;
  final shaft = result.shaft;
  final combined = result.combinedFit;

  if (hole != null && shaft != null && combined != null) {
    final fitStr = switch (combined.fitType) {
      FitType.clearance =>
        'Clearance: +${(combined.minClearanceMicrons! / 1000).toStringAsFixed(3)} '
            'to +${(combined.maxClearanceMicrons! / 1000).toStringAsFixed(3)} mm',
      FitType.interference =>
        'Interference: ${(combined.minInterferenceMicrons! / 1000).toStringAsFixed(3)} '
            'to ${(combined.maxInterferenceMicrons! / 1000).toStringAsFixed(3)} mm',
      FitType.transition =>
        'Transition: -${(combined.maxInterferenceMicrons! / 1000).toStringAsFixed(3)} '
            'to +${(combined.maxClearanceMicrons! / 1000).toStringAsFixed(3)} mm',
    };
    return 'Ø$nom ${hole.toleranceClass.designation}/${shaft.toleranceClass.designation} '
        '| Hole: ${formatMm(hole.minLimit)}–${formatMm(hole.maxLimit)} '
        '| Shaft: ${formatMm(shaft.minLimit)}–${formatMm(shaft.maxLimit)} '
        '| $fitStr';
  }

  if (hole != null) {
    return 'Ø$nom ${hole.toleranceClass.designation} '
        '| Hole: ${formatMm(hole.minLimit)}–${formatMm(hole.maxLimit)} '
        '| Mean: ${formatMm(hole.meanTarget, decimals: 4)} mm';
  }

  if (shaft != null) {
    return 'Ø$nom ${shaft.toleranceClass.designation} '
        '| Shaft: ${formatMm(shaft.minLimit)}–${formatMm(shaft.maxLimit)} '
        '| Mean: ${formatMm(shaft.meanTarget, decimals: 4)} mm';
  }

  return 'Ø$nom';
}
