/// Pure-Dart ISO 286 output data models (`HoleLimits`, `ShaftLimits`,
/// `CombinedFit`, and `FitResult`).
library;

import 'deviation_class.dart';
import 'nominal_step.dart';

/// Combined fit classification per ISO 286-1 Section 3.3.3.
enum FitType {
  /// Hole lower limit is greater than or equal to shaft upper limit (`EI >= es`).
  clearance,

  /// Hole and shaft tolerance intervals overlap (`EI < es` and `ES > ei`).
  transition,

  /// Hole upper limit is less than or equal to shaft lower limit (`ES <= ei`).
  interference,
}

/// Calculated ISO 286 dimensional limits and deviations for a hole.
final class HoleLimits {
  const HoleLimits({
    required this.nominalMm,
    required this.toleranceClass,
    required this.upperDeviationMicrons,
    required this.lowerDeviationMicrons,
    required this.maxLimit,
    required this.minLimit,
    required this.meanTarget,
    required this.toleranceWidth,
  });

  /// Nominal diameter in millimeters (`mm`).
  final double nominalMm;

  /// Selected hole tolerance class (e.g. `H7`).
  final HoleToleranceClass toleranceClass;

  /// Upper limit deviation `ES` in micrometers (`µm`).
  final double upperDeviationMicrons;

  /// Lower limit deviation `EI` in micrometers (`µm`).
  final double lowerDeviationMicrons;

  /// Maximum permissible hole diameter (`D + ES / 1000`) in millimeters (`mm`).
  final double maxLimit;

  /// Minimum permissible hole diameter (`D + EI / 1000`) in millimeters (`mm`).
  final double minLimit;

  /// Mean target dimension for CAM programming (`(minLimit + maxLimit) / 2`) in millimeters (`mm`).
  final double meanTarget;

  /// Tolerance band width (`ES - EI`) in micrometers (`µm`).
  final double toleranceWidth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HoleLimits &&
          nominalMm == other.nominalMm &&
          toleranceClass == other.toleranceClass &&
          upperDeviationMicrons == other.upperDeviationMicrons &&
          lowerDeviationMicrons == other.lowerDeviationMicrons &&
          maxLimit == other.maxLimit &&
          minLimit == other.minLimit &&
          meanTarget == other.meanTarget &&
          toleranceWidth == other.toleranceWidth;

  @override
  int get hashCode => Object.hash(
    nominalMm,
    toleranceClass,
    upperDeviationMicrons,
    lowerDeviationMicrons,
    maxLimit,
    minLimit,
    meanTarget,
    toleranceWidth,
  );

  @override
  String toString() =>
      'HoleLimits(${toleranceClass.designation} @ $nominalMm mm: '
      'ES=$upperDeviationMicrons µm, EI=$lowerDeviationMicrons µm, '
      'limits=$minLimit..$maxLimit mm, mean=$meanTarget mm)';
}

/// Calculated ISO 286 dimensional limits and deviations for a shaft.
final class ShaftLimits {
  const ShaftLimits({
    required this.nominalMm,
    required this.toleranceClass,
    required this.es,
    required this.ei,
    required this.maxLimit,
    required this.minLimit,
    required this.meanTarget,
    required this.toleranceWidth,
  });

  /// Nominal diameter in millimeters (`mm`).
  final double nominalMm;

  /// Selected shaft tolerance class (e.g. `g6`).
  final ShaftToleranceClass toleranceClass;

  /// Upper limit deviation `es` in micrometers (`µm`).
  final double es;

  /// Lower limit deviation `ei` in micrometers (`µm`).
  final double ei;

  /// Alias for [es] in micrometers (`µm`).
  double get upperDeviationMicrons => es;

  /// Alias for [ei] in micrometers (`µm`).
  double get lowerDeviationMicrons => ei;

  /// Maximum permissible shaft diameter (`D + es / 1000`) in millimeters (`mm`).
  final double maxLimit;

  /// Minimum permissible shaft diameter (`D + ei / 1000`) in millimeters (`mm`).
  final double minLimit;

  /// Mean target dimension for CAM programming (`(minLimit + maxLimit) / 2`) in millimeters (`mm`).
  final double meanTarget;

  /// Tolerance band width (`es - ei`) in micrometers (`µm`).
  final double toleranceWidth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ShaftLimits &&
          nominalMm == other.nominalMm &&
          toleranceClass == other.toleranceClass &&
          es == other.es &&
          ei == other.ei &&
          maxLimit == other.maxLimit &&
          minLimit == other.minLimit &&
          meanTarget == other.meanTarget &&
          toleranceWidth == other.toleranceWidth;

  @override
  int get hashCode => Object.hash(
    nominalMm,
    toleranceClass,
    es,
    ei,
    maxLimit,
    minLimit,
    meanTarget,
    toleranceWidth,
  );

  @override
  String toString() =>
      'ShaftLimits(${toleranceClass.designation} @ $nominalMm mm: '
      'es=$es µm, ei=$ei µm, limits=$minLimit..$maxLimit mm, mean=$meanTarget mm)';
}

/// Combined mating fit analysis when both a hole and a shaft are selected.
final class CombinedFit {
  const CombinedFit({
    required this.fitType,
    required this.minClearanceOrMaxInterference,
    required this.maxClearanceOrMinInterference,
    required this.fitTolerance,
  });

  /// Fit classification (`clearance`, `transition`, or `interference`).
  final FitType fitType;

  /// Signed extreme fit value `EI - es` in micrometers (`µm`).
  ///
  /// - Positive (or zero) in a clearance fit: minimum clearance.
  /// - Negative in a transition or interference fit: magnitude is maximum interference.
  final double minClearanceOrMaxInterference;

  /// Signed extreme fit value `ES - ei` in micrometers (`µm`).
  ///
  /// - Positive in a clearance or transition fit: maximum clearance.
  /// - Negative (or zero) in an interference fit: magnitude is minimum interference.
  final double maxClearanceOrMinInterference;

  /// Total span of the fit (`hole.toleranceWidth + shaft.toleranceWidth`) in micrometers (`µm`).
  final double fitTolerance;

  /// Minimum clearance magnitude (`µm`) for clearance fits; `null` otherwise.
  double? get minClearanceMicrons =>
      fitType == FitType.clearance ? minClearanceOrMaxInterference : null;

  /// Maximum clearance magnitude (`µm`) for clearance and transition fits; `null` for interference fits.
  double? get maxClearanceMicrons =>
      fitType == FitType.interference ? null : maxClearanceOrMinInterference;

  /// Minimum interference magnitude (`µm`, non-negative) for interference fits; `null` otherwise.
  double? get minInterferenceMicrons =>
      fitType == FitType.interference ? -maxClearanceOrMinInterference : null;

  /// Maximum interference magnitude (`µm`, positive) for interference and transition fits; `null` for clearance fits.
  double? get maxInterferenceMicrons =>
      fitType == FitType.clearance ? null : -minClearanceOrMaxInterference;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CombinedFit &&
          fitType == other.fitType &&
          minClearanceOrMaxInterference ==
              other.minClearanceOrMaxInterference &&
          maxClearanceOrMinInterference ==
              other.maxClearanceOrMinInterference &&
          fitTolerance == other.fitTolerance;

  @override
  int get hashCode => Object.hash(
    fitType,
    minClearanceOrMaxInterference,
    maxClearanceOrMinInterference,
    fitTolerance,
  );

  @override
  String toString() =>
      'CombinedFit(fitType: $fitType, '
      'EI-es: $minClearanceOrMaxInterference µm, '
      'ES-ei: $maxClearanceOrMinInterference µm)';
}

/// Complete ISO 286 calculation output for a nominal diameter, optional hole
/// tolerance class, and optional shaft tolerance class.
final class FitResult {
  const FitResult({
    required this.nominalMm,
    required this.primaryStep,
    required this.intermediateStep,
    this.hole,
    this.shaft,
    this.combinedFit,
  });

  /// Nominal diameter in millimeters (`mm`).
  final double nominalMm;

  /// Active primary ISO 286 nominal step (`0 < D <= 500 mm`).
  final NominalSizeStep primaryStep;

  /// Active intermediate ISO 286 nominal step (`0 < D <= 500 mm`).
  final NominalSizeStep intermediateStep;

  /// Calculated hole limits when a hole class was provided.
  final HoleLimits? hole;

  /// Calculated shaft limits when a shaft class was provided.
  final ShaftLimits? shaft;

  /// Combined fit result when both hole and shaft classes were provided.
  final CombinedFit? combinedFit;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FitResult &&
          nominalMm == other.nominalMm &&
          primaryStep == other.primaryStep &&
          intermediateStep == other.intermediateStep &&
          hole == other.hole &&
          shaft == other.shaft &&
          combinedFit == other.combinedFit;

  @override
  int get hashCode => Object.hash(
    nominalMm,
    primaryStep,
    intermediateStep,
    hole,
    shaft,
    combinedFit,
  );

  @override
  String toString() =>
      'FitResult(nominal: $nominalMm mm, hole: $hole, shaft: $shaft, '
      'combinedFit: $combinedFit)';
}
