import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/wear/wear.dart';
import 'calculator_providers.dart';

/// Whether tolerance limits are synced from the active ISO 286 fit or entered manually.
enum ToleranceSource { iso286, custom }

/// User inputs for the CNC milling radius wear compensation calculator.
class WearInputState {
  const WearInputState({
    required this.featureType,
    required this.source,
    required this.aimPercent,
    required this.measuredText,
    required this.currentWearText,
    required this.programmedNominalText,
    required this.programmedStockText,
    required this.customNominalText,
    required this.customUpperDevText,
    required this.customLowerDevText,
  });

  final FeatureType featureType;
  final ToleranceSource source;
  final double aimPercent;
  final String measuredText;
  final String currentWearText;
  final String programmedNominalText;
  final String programmedStockText;
  final String customNominalText;
  final String customUpperDevText;
  final String customLowerDevText;

  WearInputState copyWith({
    FeatureType? featureType,
    ToleranceSource? source,
    double? aimPercent,
    String? measuredText,
    String? currentWearText,
    String? programmedNominalText,
    String? programmedStockText,
    String? customNominalText,
    String? customUpperDevText,
    String? customLowerDevText,
  }) {
    return WearInputState(
      featureType: featureType ?? this.featureType,
      source: source ?? this.source,
      aimPercent: aimPercent ?? this.aimPercent,
      measuredText: measuredText ?? this.measuredText,
      currentWearText: currentWearText ?? this.currentWearText,
      programmedNominalText:
          programmedNominalText ?? this.programmedNominalText,
      programmedStockText: programmedStockText ?? this.programmedStockText,
      customNominalText: customNominalText ?? this.customNominalText,
      customUpperDevText: customUpperDevText ?? this.customUpperDevText,
      customLowerDevText: customLowerDevText ?? this.customLowerDevText,
    );
  }
}

/// Resolved view model combining [WearInputState], active ISO 286 limits, and [WearCalculationOutcome].
class WearComputedState {
  const WearComputedState({
    required this.inputs,
    required this.toleranceLabel,
    required this.minLimitMm,
    required this.maxLimitMm,
    required this.outcome,
  });

  final WearInputState inputs;
  final String toleranceLabel;
  final double? minLimitMm;
  final double? maxLimitMm;
  final WearCalculationOutcome outcome;

  WearResult? get validResult => outcome.valueOrNull;
  String? get errorMessage => outcome.errorOrNull?.message;
}

final wearInputProvider = NotifierProvider<WearInputNotifier, WearInputState>(
  WearInputNotifier.new,
);

class WearInputNotifier extends Notifier<WearInputState> {
  @override
  WearInputState build() {
    return const WearInputState(
      featureType: FeatureType.hole,
      source: ToleranceSource.iso286,
      aimPercent: 50.0,
      measuredText: '25.002',
      currentWearText: '',
      programmedNominalText: '',
      programmedStockText: '',
      customNominalText: '25',
      customUpperDevText: '+0.021',
      customLowerDevText: '0.000',
    );
  }

  void setFeatureType(FeatureType type) {
    state = state.copyWith(featureType: type);
  }

  void setSource(ToleranceSource source) {
    state = state.copyWith(source: source);
  }

  void setAimPercent(double percent) {
    state = state.copyWith(aimPercent: percent.clamp(0.0, 100.0));
  }

  void setMeasuredText(String value) {
    state = state.copyWith(measuredText: value);
  }

  void setCurrentWearText(String value) {
    state = state.copyWith(currentWearText: value);
  }

  void setProgrammedNominalText(String value) {
    state = state.copyWith(programmedNominalText: value);
  }

  void setProgrammedStockText(String value) {
    state = state.copyWith(programmedStockText: value);
  }

  void setCustomNominalText(String value) {
    state = state.copyWith(customNominalText: value);
  }

  void setCustomUpperDevText(String value) {
    state = state.copyWith(customUpperDevText: value);
  }

  void setCustomLowerDevText(String value) {
    state = state.copyWith(customLowerDevText: value);
  }
}

/// Derived provider recomputing CNC radius wear whenever inputs or active ISO 286 fit change.
final wearComputedProvider = Provider<WearComputedState>((ref) {
  final inputs = ref.watch(wearInputProvider);
  final calcState = ref.watch(calculatorProvider);

  double? minLimit;
  double? maxLimit;
  String label;
  String? sourceError;

  if (inputs.source == ToleranceSource.iso286) {
    final fit = calcState.validFit;
    if (fit == null) {
      label = 'ISO 286 (Invalid)';
      sourceError =
          'Select a valid ISO 286 fit on the Fits tab or switch to Custom.';
    } else if (inputs.featureType == FeatureType.hole) {
      final hole = fit.hole;
      if (hole == null) {
        label = 'ISO 286 Hole (None)';
        sourceError = 'No Hole class selected on the Fits tab. Select one or switch to Custom.';
      } else {
        minLimit = hole.minLimit;
        maxLimit = hole.maxLimit;
        label =
            'Ø${formatNominal(fit.nominalMm)} ${hole.toleranceClass.designation}';
      }
    } else {
      final shaft = fit.shaft;
      if (shaft == null) {
        label = 'ISO 286 Shaft (None)';
        sourceError = 'No Shaft class selected on the Fits tab. Select one or switch to Custom.';
      } else {
        minLimit = shaft.minLimit;
        maxLimit = shaft.maxLimit;
        label =
            'Ø${formatNominal(fit.nominalMm)} ${shaft.toleranceClass.designation}';
      }
    }
  } else {
    final nom = _parseDouble(inputs.customNominalText);
    final upper = _parseDouble(inputs.customUpperDevText);
    final lower = _parseDouble(inputs.customLowerDevText);
    label = nom != null ? 'Custom Ø${formatNominal(nom)}' : 'Custom Tolerance';
    if (nom == null || upper == null || lower == null) {
      sourceError = 'Enter numeric Nominal, Upper, and Lower deviations (mm).';
    } else {
      minLimit = nom + lower;
      maxLimit = nom + upper;
    }
  }

  if (sourceError != null || minLimit == null || maxLimit == null) {
    return WearComputedState(
      inputs: inputs,
      toleranceLabel: label,
      minLimitMm: minLimit,
      maxLimitMm: maxLimit,
      outcome: WearFailure(
        WearValidationError(sourceError ?? 'Enter valid tolerance limits.'),
      ),
    );
  }

  final measured = _parseDouble(inputs.measuredText);
  if (measured == null) {
    return WearComputedState(
      inputs: inputs,
      toleranceLabel: label,
      minLimitMm: minLimit,
      maxLimitMm: maxLimit,
      outcome: const WearFailure(
        WearValidationError('Enter a probed / measured diameter in mm.'),
      ),
    );
  }

  double? currentWear;
  final trimmedWear = inputs.currentWearText.trim();
  if (trimmedWear.isNotEmpty) {
    currentWear = _parseDouble(trimmedWear);
    if (currentWear == null) {
      return WearComputedState(
        inputs: inputs,
        toleranceLabel: label,
        minLimitMm: minLimit,
        maxLimitMm: maxLimit,
        outcome: const WearFailure(
          WearValidationError(
            'Current radius wear must be a valid number (mm).',
          ),
        ),
      );
    }
  }

  double? programmedNominal;
  final trimmedProgNom = inputs.programmedNominalText.trim();
  if (trimmedProgNom.isNotEmpty) {
    programmedNominal = _parseDouble(trimmedProgNom);
    if (programmedNominal == null) {
      return WearComputedState(
        inputs: inputs,
        toleranceLabel: label,
        minLimitMm: minLimit,
        maxLimitMm: maxLimit,
        outcome: const WearFailure(
          WearValidationError(
            'Programmed nominal diameter must be a valid number (mm).',
          ),
        ),
      );
    }
  }

  double programmedStock = 0.0;
  final trimmedStock = inputs.programmedStockText.trim();
  if (trimmedStock.isNotEmpty) {
    final parsedStock = _parseDouble(trimmedStock);
    if (parsedStock == null) {
      return WearComputedState(
        inputs: inputs,
        toleranceLabel: label,
        minLimitMm: minLimit,
        maxLimitMm: maxLimit,
        outcome: const WearFailure(
          WearValidationError('Programmed stock must be a valid number (mm).'),
        ),
      );
    }
    programmedStock = parsedStock;
  }

  final outcome = RadiusWearCalculator.calculate(
    featureType: inputs.featureType,
    minLimitMm: minLimit,
    maxLimitMm: maxLimit,
    measuredDiameterMm: measured,
    aimPercent: inputs.aimPercent,
    currentRadiusWearMm: currentWear,
    programmedNominalMm: programmedNominal,
    programmedRadialStockMm: programmedStock,
  );

  return WearComputedState(
    inputs: inputs,
    toleranceLabel: label,
    minLimitMm: minLimit,
    maxLimitMm: maxLimit,
    outcome: outcome,
  );
});

double? _parseDouble(String raw) {
  final normalized = raw.trim().replaceAll(',', '.');
  if (normalized.isEmpty) return null;
  return double.tryParse(normalized);
}

/// Formats a signed wear value in mm with 4 decimal places (`-0.0043`, `+0.0020`, `0.0000`).
String formatSignedWearMm(double value) {
  if (value.abs() <= 1e-7) {
    return '0.0000';
  }
  final sign = value > 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(4)}';
}

/// Formats a signed wear value in µm (`-4.3 µm`, `+2 µm`, `0 µm`).
String formatSignedWearMicrons(double valueMm) {
  final microns = valueMm * 1000.0;
  if (microns.abs() < 0.05) {
    return '0 µm';
  }
  final rounded = (microns * 10).round() / 10.0;
  final sign = rounded > 0 ? '+' : '';
  final mag = rounded == rounded.roundToDouble()
      ? rounded.toInt().toString()
      : rounded.toStringAsFixed(1);
  return '$sign$mag µm';
}
