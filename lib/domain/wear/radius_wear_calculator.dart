import 'wear_models.dart';

/// Pure-Dart CNC cutter radius wear (`G41`/`G42`) compensation calculator.
abstract final class RadiusWearCalculator {
  static const double _zeroEpsilon = 1e-7;

  /// Computes incremental radius wear (`ΔR`) and diameter wear (`ΔD`) corrections
  /// from tolerance limits, target aim percentage, and a probed measurement.
  static WearCalculationOutcome calculate({
    required FeatureType featureType,
    required double minLimitMm,
    required double maxLimitMm,
    required double measuredDiameterMm,
    double aimPercent = 50.0,
    double? currentRadiusWearMm,
  }) {
    if (!minLimitMm.isFinite || !maxLimitMm.isFinite) {
      return const WearFailure(
        WearValidationError('Enter valid finite tolerance limits.'),
      );
    }
    if (minLimitMm <= 0 || maxLimitMm <= 0) {
      return const WearFailure(
        WearValidationError('Tolerance limits must be greater than 0 mm.'),
      );
    }
    if (maxLimitMm < minLimitMm) {
      return const WearFailure(
        WearValidationError(
          'Max limit must be greater than or equal to Min limit.',
        ),
      );
    }
    if (!measuredDiameterMm.isFinite || measuredDiameterMm <= 0) {
      return const WearFailure(
        WearValidationError('Enter a probed diameter greater than 0 mm.'),
      );
    }
    if (!aimPercent.isFinite || aimPercent < 0 || aimPercent > 100) {
      return const WearFailure(
        WearValidationError('Target aim position must be between 0% and 100%.'),
      );
    }
    if (currentRadiusWearMm != null && !currentRadiusWearMm.isFinite) {
      return const WearFailure(
        WearValidationError('Current radius wear must be a finite number.'),
      );
    }

    final width = maxLimitMm - minLimitMm;
    final targetDiameter = minLimitMm + (aimPercent / 100.0) * width;
    final diameterError = measuredDiameterMm - targetDiameter;

    // CNC G41/G42 universal wear sign convention:
    //   Negative ΔR -> control assumes smaller tool -> moves closer -> cuts MORE material.
    //   Positive ΔR -> control assumes larger tool  -> moves away   -> cuts LESS material.
    //
    // Hole (internal): measured < target (too small) -> need to cut more -> ΔR < 0.
    //   ΔR = (measured - target) / 2
    // Boss (external): measured > target (too big)   -> need to cut more -> ΔR < 0.
    //   ΔR = (target - measured) / 2
    final rawRadiusDelta = switch (featureType) {
      FeatureType.hole => (measuredDiameterMm - targetDiameter) / 2.0,
      FeatureType.boss => (targetDiameter - measuredDiameterMm) / 2.0,
    };

    final radiusWearDelta = rawRadiusDelta.abs() <= _zeroEpsilon
        ? 0.0
        : rawRadiusDelta;
    final diameterWearDelta = radiusWearDelta * 2.0;

    final WearDirection direction;
    if (radiusWearDelta < -_zeroEpsilon) {
      direction = WearDirection.cutMore;
    } else if (radiusWearDelta > _zeroEpsilon) {
      direction = WearDirection.cutLess;
    } else {
      direction = WearDirection.onTarget;
    }

    final MeasurementStatus status;
    if (measuredDiameterMm >= minLimitMm - _zeroEpsilon &&
        measuredDiameterMm <= maxLimitMm + _zeroEpsilon) {
      status = MeasurementStatus.inTolerance;
    } else {
      final isReworkable = switch (featureType) {
        FeatureType.hole => measuredDiameterMm < minLimitMm - _zeroEpsilon,
        FeatureType.boss => measuredDiameterMm > maxLimitMm + _zeroEpsilon,
      };
      status = isReworkable
          ? MeasurementStatus.reworkable
          : MeasurementStatus.outOfSpec;
    }

    final newRadiusWear = currentRadiusWearMm != null
        ? currentRadiusWearMm + radiusWearDelta
        : null;

    final measuredBandPercent = width > _zeroEpsilon
        ? ((measuredDiameterMm - minLimitMm) / width) * 100.0
        : null;

    return WearSuccess(
      WearResult(
        featureType: featureType,
        minLimitMm: minLimitMm,
        maxLimitMm: maxLimitMm,
        aimPercent: aimPercent,
        targetDiameterMm: targetDiameter,
        measuredDiameterMm: measuredDiameterMm,
        diameterErrorMm: diameterError,
        radiusWearDeltaMm: radiusWearDelta,
        diameterWearDeltaMm: diameterWearDelta,
        currentRadiusWearMm: currentRadiusWearMm,
        newRadiusWearMm: newRadiusWear,
        measuredBandPercent: measuredBandPercent,
        status: status,
        direction: direction,
      ),
    );
  }

  /// Formats a single-line shop-floor summary suitable for clipboard copying.
  static String formatSummary(WearResult result, {String? toleranceLabel}) {
    final prefix = toleranceLabel != null && toleranceLabel.isNotEmpty
        ? '$toleranceLabel (${result.featureType.shortLabel})'
        : result.featureType.label;
    final parts = <String>[
      prefix,
      'Limits: ${result.minLimitMm.toStringAsFixed(3)}–${result.maxLimitMm.toStringAsFixed(3)} mm',
      'Aim (${result.aimPercent.round()}%): ${result.targetDiameterMm.toStringAsFixed(4)} mm',
      'Probed: ${result.measuredDiameterMm.toStringAsFixed(4)} mm',
      'ΔR Wear: ${_formatSignedMm(result.radiusWearDeltaMm)} mm',
      'ΔD Wear: ${_formatSignedMm(result.diameterWearDeltaMm)} mm',
      if (result.newRadiusWearMm != null)
        'New R Wear: ${_formatSignedMm(result.newRadiusWearMm!)} mm',
      'Status: ${result.status.label}',
    ];
    return parts.join(' | ');
  }

  static String _formatSignedMm(double value) {
    if (value.abs() <= _zeroEpsilon) {
      return '0.0000';
    }
    final sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(4)}';
  }
}
