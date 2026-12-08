/// Type of milled CNC feature being probed and compensated with G41/G42.
enum FeatureType {
  /// Internal feature (hole, bore, circular pocket).
  hole(label: 'Hole / Bore', shortLabel: 'Hole'),

  /// External feature (boss, shaft, pin).
  boss(label: 'Boss / Shaft', shortLabel: 'Boss');

  const FeatureType({required this.label, required this.shortLabel});

  final String label;
  final String shortLabel;
}

/// Disposition of the probed feature relative to its tolerance limits.
enum MeasurementStatus {
  /// Measured (or predicted finish) diameter is within `[minLimitMm, maxLimitMm]`.
  inTolerance(label: 'In Tolerance'),

  /// Excess material remains (undersize hole or oversize boss) and can be
  /// re-cut after adjusting tool wear.
  reworkable(label: 'Reworkable'),

  /// Too much material has been (or would be) removed (oversize hole or undersize boss).
  outOfSpec(label: 'Out of Spec');

  const MeasurementStatus({required this.label});

  final String label;
}

/// Direction of cutter radius wear adjustment on the CNC control.
enum WearDirection {
  /// Negative wear adjustment: tool moves closer to contour and removes more material.
  cutMore,

  /// Positive wear adjustment: tool moves away from contour and removes less material.
  cutLess,

  /// Measured feature is already at the target diameter.
  onTarget,
}

/// Validation error returned when wear calculation inputs are invalid.
class WearValidationError {
  const WearValidationError(this.message);

  final String message;
}

/// Result wrapper for [RadiusWearCalculator.calculate].
sealed class WearCalculationOutcome {
  const WearCalculationOutcome();

  bool get isSuccess => this is WearSuccess;

  WearResult? get valueOrNull => switch (this) {
    WearSuccess(:final value) => value,
    WearFailure() => null,
  };

  WearValidationError? get errorOrNull => switch (this) {
    WearSuccess() => null,
    WearFailure(:final error) => error,
  };
}

final class WearSuccess extends WearCalculationOutcome {
  const WearSuccess(this.value);

  final WearResult value;
}

final class WearFailure extends WearCalculationOutcome {
  const WearFailure(this.error);

  final WearValidationError error;
}

/// Computed CNC cutter radius wear compensation result.
class WearResult {
  const WearResult({
    required this.featureType,
    required this.minLimitMm,
    required this.maxLimitMm,
    required this.aimPercent,
    required this.targetDiameterMm,
    required this.measuredDiameterMm,
    required this.programmedRadialStockMm,
    required this.predictedFinishDiameterMm,
    required this.diameterErrorMm,
    required this.radiusWearDeltaMm,
    required this.diameterWearDeltaMm,
    required this.status,
    required this.direction,
    this.programmedNominalMm,
    this.expectedProbedDiameterMm,
    this.toolErrorVsProgramMm,
    this.currentRadiusWearMm,
    this.newRadiusWearMm,
    this.measuredBandPercent,
  });

  final FeatureType featureType;

  /// Minimum acceptable diameter (mm).
  final double minLimitMm;

  /// Maximum acceptable diameter (mm).
  final double maxLimitMm;

  /// Target aim position inside the tolerance band (`0` = Min, `50` = Mid, `100` = Max).
  final double aimPercent;

  /// Target diameter corresponding to [aimPercent] (mm).
  final double targetDiameterMm;

  /// Probed / measured diameter (mm).
  final double measuredDiameterMm;

  /// Optional CAM-programmed nominal finish diameter (mm).
  final double? programmedNominalMm;

  /// Radial stock left on the wall during the probed pre-finish pass (mm, per side).
  /// `0.0` indicates a finish pass (no remaining stock).
  final double programmedRadialStockMm;

  /// Expected diameter of the probed pass given [programmedNominalMm] and
  /// [programmedRadialStockMm], when [programmedNominalMm] is provided (mm).
  final double? expectedProbedDiameterMm;

  /// Actual vs programmed cutter error (`measuredDiameterMm - expectedProbedDiameterMm`),
  /// when [programmedNominalMm] is provided (mm).
  final double? toolErrorVsProgramMm;

  /// Predicted finish diameter if the finish pass (`0` stock) runs without changing wear (mm).
  /// Equal to `measuredDiameterMm + 2 * stock` (Hole) or `measuredDiameterMm - 2 * stock` (Boss).
  final double predictedFinishDiameterMm;

  /// `predictedFinishDiameterMm - targetDiameterMm` (mm).
  final double diameterErrorMm;

  /// Incremental **Radius Wear** adjustment (`ΔR`) to apply in CNC control (mm).
  ///
  /// Negative (`-`) = cut more material (enlarge hole or shrink boss).
  /// Positive (`+`) = cut less material (shrink hole or enlarge boss).
  final double radiusWearDeltaMm;

  /// Incremental **Diameter Wear** adjustment (`ΔD = 2 × ΔR`) for controls
  /// configured in diameter wear mode (mm).
  final double diameterWearDeltaMm;

  /// Optional current radius wear already entered in the CNC tool table (mm).
  final double? currentRadiusWearMm;

  /// Resulting absolute radius wear (`currentRadiusWearMm + radiusWearDeltaMm`),
  /// when [currentRadiusWearMm] is provided (mm).
  final double? newRadiusWearMm;

  /// Position of [predictedFinishDiameterMm] relative to `[minLimitMm, maxLimitMm]` in percent.
  /// `null` if `maxLimitMm == minLimitMm`.
  final double? measuredBandPercent;

  final MeasurementStatus status;
  final WearDirection direction;

  /// Whether a non-zero pre-finish radial stock was specified.
  bool get hasPreFinishStock => programmedRadialStockMm > 1e-7;

  /// Total tolerance width `maxLimitMm - minLimitMm` (mm).
  double get toleranceWidthMm => maxLimitMm - minLimitMm;

  /// Radius wear adjustment in micrometers (`µm`).
  double get radiusWearDeltaMicrons => radiusWearDeltaMm * 1000.0;

  /// Diameter wear adjustment in micrometers (`µm`).
  double get diameterWearDeltaMicrons => diameterWearDeltaMm * 1000.0;

  /// Concise shop-floor action explanation for the machinist.
  String get operatorGuidance {
    final passLabel = hasPreFinishStock ? 'finish pass' : 'next pass';
    return switch ((direction, featureType)) {
      (WearDirection.onTarget, _) =>
        'On target — run $passLabel with no wear adjustment.',
      (WearDirection.cutMore, FeatureType.hole) =>
        'Apply negative wear before $passLabel to cut more material (enlarge bore).',
      (WearDirection.cutLess, FeatureType.hole) =>
        'Apply positive wear before $passLabel to cut less material (smaller bore).',
      (WearDirection.cutMore, FeatureType.boss) =>
        'Apply negative wear before $passLabel to cut more material (shrink boss).',
      (WearDirection.cutLess, FeatureType.boss) =>
        'Apply positive wear before $passLabel to cut less material (larger boss).',
    };
  }
}
