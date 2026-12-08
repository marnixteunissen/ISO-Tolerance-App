import 'wear_models.dart';

/// Pure-Dart CNC cutter radius wear (`G41`/`G42`) compensation calculator.
abstract final class RadiusWearCalculator {
  static const double _zeroEpsilon = 1e-7;

  /// Computes incremental radius wear (`ΔR`) and diameter wear (`ΔD`) corrections
  /// from tolerance limits, target aim percentage, a probed measurement, and
  /// optional pre-finish radial stock + CAM programmed nominal diameter.
  static WearCalculationOutcome calculate({
    required FeatureType featureType,
    required double minLimitMm,
    required double maxLimitMm,
    required double measuredDiameterMm,
    double aimPercent = 50.0,
    double? currentRadiusWearMm,
    double? programmedNominalMm,
    double programmedRadialStockMm = 0.0,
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
    if (programmedNominalMm != null &&
        (!programmedNominalMm.isFinite || programmedNominalMm <= 0)) {
      return const WearFailure(
        WearValidationError(
          'Programmed nominal diameter must be greater than 0 mm.',
        ),
      );
    }
    if (!programmedRadialStockMm.isFinite || programmedRadialStockMm < 0) {
      return const WearFailure(
        WearValidationError('Programmed stock must be 0 or greater (mm).'),
      );
    }

    final width = maxLimitMm - minLimitMm;
    final targetDiameter = minLimitMm + (aimPercent / 100.0) * width;

    // Removing programmed radial stock on the finish pass changes diameter by 2 * stock:
    //   Hole (internal): finish bore grows by +2 * stock
    //   Boss (external): finish boss shrinks by -2 * stock
    final predictedFinishDiameter = switch (featureType) {
      FeatureType.hole => measuredDiameterMm + 2.0 * programmedRadialStockMm,
      FeatureType.boss => measuredDiameterMm - 2.0 * programmedRadialStockMm,
    };

    final double? expectedProbedDiameter = programmedNominalMm == null
        ? null
        : switch (featureType) {
            FeatureType.hole =>
              programmedNominalMm - 2.0 * programmedRadialStockMm,
            FeatureType.boss =>
              programmedNominalMm + 2.0 * programmedRadialStockMm,
          };

    final double? toolErrorVsProgram = expectedProbedDiameter == null
        ? null
        : measuredDiameterMm - expectedProbedDiameter;

    final diameterError = predictedFinishDiameter - targetDiameter;

    // CNC G41/G42 universal wear sign convention:
    //   Negative ΔR -> control assumes smaller tool -> moves closer -> cuts MORE material.
    //   Positive ΔR -> control assumes larger tool  -> moves away   -> cuts LESS material.
    final rawRadiusDelta = switch (featureType) {
      FeatureType.hole => (predictedFinishDiameter - targetDiameter) / 2.0,
      FeatureType.boss => (targetDiameter - predictedFinishDiameter) / 2.0,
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

    // If the probed pass ALREADY removed too much material (oversize hole / undersize boss),
    // the part is immediately Out of Spec even if stock was programmed.
    final alreadyScrapped = switch (featureType) {
      FeatureType.hole => measuredDiameterMm > maxLimitMm + _zeroEpsilon,
      FeatureType.boss => measuredDiameterMm < minLimitMm - _zeroEpsilon,
    };

    final MeasurementStatus status;
    if (alreadyScrapped) {
      status = MeasurementStatus.outOfSpec;
    } else if (predictedFinishDiameter >= minLimitMm - _zeroEpsilon &&
        predictedFinishDiameter <= maxLimitMm + _zeroEpsilon) {
      status = MeasurementStatus.inTolerance;
    } else {
      final isReworkable = switch (featureType) {
        FeatureType.hole => predictedFinishDiameter < minLimitMm - _zeroEpsilon,
        FeatureType.boss => predictedFinishDiameter > maxLimitMm + _zeroEpsilon,
      };
      status = isReworkable
          ? MeasurementStatus.reworkable
          : MeasurementStatus.outOfSpec;
    }

    final newRadiusWear = currentRadiusWearMm != null
        ? currentRadiusWearMm + radiusWearDelta
        : null;

    final measuredBandPercent = width > _zeroEpsilon
        ? ((predictedFinishDiameter - minLimitMm) / width) * 100.0
        : null;

    return WearSuccess(
      WearResult(
        featureType: featureType,
        minLimitMm: minLimitMm,
        maxLimitMm: maxLimitMm,
        aimPercent: aimPercent,
        targetDiameterMm: targetDiameter,
        measuredDiameterMm: measuredDiameterMm,
        programmedNominalMm: programmedNominalMm,
        programmedRadialStockMm: programmedRadialStockMm,
        expectedProbedDiameterMm: expectedProbedDiameter,
        toolErrorVsProgramMm: toolErrorVsProgram,
        predictedFinishDiameterMm: predictedFinishDiameter,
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
      if (result.programmedNominalMm != null)
        'Prog Ø: ${result.programmedNominalMm!.toStringAsFixed(4)} mm',
      if (result.hasPreFinishStock)
        'Stock: ${result.programmedRadialStockMm.toStringAsFixed(3)} mm/side',
      'Probed: ${result.measuredDiameterMm.toStringAsFixed(4)} mm',
      if (result.hasPreFinishStock)
        'Pred Finish: ${result.predictedFinishDiameterMm.toStringAsFixed(4)} mm',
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
