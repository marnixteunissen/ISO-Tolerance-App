/// Stateless pure-Dart ISO 286-1 / ISO 286-2 tolerance and fit calculation engine.
library;

import 'deviation_class.dart';
import 'fit_models.dart';
import 'fundamental_deviations.dart';
import 'iso286_error.dart';
import 'it_grade.dart';
import 'nominal_step.dart';

/// Pure-Dart calculator for ISO 286-1 / ISO 286-2 limits and fits (`0 < D <= 500 mm`).
abstract final class Iso286Calculator {
  /// Validates [nominalMm] against ISO 286 v1 bounds (`0 < D <= 500 mm`).
  ///
  /// Returns `null` when valid, or an [InvalidNominalDiameterError] otherwise.
  static InvalidNominalDiameterError? validateNominalDiameter(
    double nominalMm,
  ) {
    if (!nominalMm.isFinite) {
      return InvalidNominalDiameterError(
        nominalMm: nominalMm,
        message: 'Nominal diameter must be a finite number.',
      );
    }
    if (nominalMm <= iso286MinNominalExclusiveMm ||
        nominalMm > iso286MaxNominalInclusiveMm) {
      return InvalidNominalDiameterError(
        nominalMm: nominalMm,
        message:
            'Nominal diameter must satisfy 0 < D <= 500 mm (got $nominalMm mm).',
      );
    }
    return null;
  }

  /// Calculates the ISO 286-1 standard tolerance factor `i` in micrometers
  /// (`0.45 * cbrt(D_geom) + 0.001 * D_geom`) for [nominalMm].
  static Iso286Result<double> standardToleranceFactorMicrons(double nominalMm) {
    final error = validateNominalDiameter(nominalMm);
    if (error != null) {
      return Iso286Failure(error);
    }
    final step = findPrimaryStep(nominalMm)!;
    return Iso286Success(step.standardToleranceFactorMicrons);
  }

  /// Returns the ISO 286-1:2010 Table 1 standard tolerance value (`µm`) for
  /// [nominalMm] and [grade].
  static Iso286Result<double> standardToleranceMicrons({
    required double nominalMm,
    required ItGrade grade,
  }) {
    final error = validateNominalDiameter(nominalMm);
    if (error != null) {
      return Iso286Failure(error);
    }
    if (nominalMm <= 1.0 && grade.gradeNumber >= 14) {
      return Iso286Failure(
        UnsupportedToleranceCombinationError(
          nominalMm: nominalMm,
          designation: grade.label,
          message:
              'Standard tolerance grades IT14 to IT18 are not permitted for '
              'nominal sizes <= 1 mm per ISO 286-1.',
        ),
      );
    }
    final step = findPrimaryStep(nominalMm)!;
    return Iso286Success(standardToleranceForStepMicrons(step, grade));
  }

  /// Calculates hole limits and deviations for [nominalMm] and [holeClass].
  static Iso286Result<HoleLimits> calculateHole({
    required double nominalMm,
    required HoleToleranceClass holeClass,
  }) {
    final error = validateNominalDiameter(nominalMm);
    if (error != null) {
      return Iso286Failure(error);
    }
    final primaryStep = findPrimaryStep(nominalMm)!;
    final intermediateStep = findIntermediateStep(nominalMm)!;

    final deviationResult = resolveHoleDeviations(
      nominalMm: nominalMm,
      primaryStep: primaryStep,
      intermediateStep: intermediateStep,
      holeClass: holeClass,
    );

    return deviationResult.fold(
      onFailure: Iso286Failure.new,
      onSuccess: (pair) => Iso286Success(
        _buildHoleLimits(
          nominalMm: nominalMm,
          holeClass: holeClass,
          pair: pair,
        ),
      ),
    );
  }

  /// Calculates shaft limits and deviations for [nominalMm] and [shaftClass].
  static Iso286Result<ShaftLimits> calculateShaft({
    required double nominalMm,
    required ShaftToleranceClass shaftClass,
  }) {
    final error = validateNominalDiameter(nominalMm);
    if (error != null) {
      return Iso286Failure(error);
    }
    final primaryStep = findPrimaryStep(nominalMm)!;
    final intermediateStep = findIntermediateStep(nominalMm)!;

    final deviationResult = resolveShaftDeviations(
      nominalMm: nominalMm,
      primaryStep: primaryStep,
      intermediateStep: intermediateStep,
      shaftClass: shaftClass,
    );

    return deviationResult.fold(
      onFailure: Iso286Failure.new,
      onSuccess: (pair) => Iso286Success(
        _buildShaftLimits(
          nominalMm: nominalMm,
          shaftClass: shaftClass,
          pair: pair,
        ),
      ),
    );
  }

  /// Calculates hole limits, shaft limits, and (when both are provided) the
  /// combined ISO 286 fit classification and clearances/interferences.
  static Iso286Result<FitResult> calculateFit({
    required double nominalMm,
    HoleToleranceClass? holeClass,
    ShaftToleranceClass? shaftClass,
  }) {
    final diameterError = validateNominalDiameter(nominalMm);
    if (diameterError != null) {
      return Iso286Failure(diameterError);
    }
    if (holeClass == null && shaftClass == null) {
      return const Iso286Failure(MissingFeatureSelectionError());
    }

    final primaryStep = findPrimaryStep(nominalMm)!;
    final intermediateStep = findIntermediateStep(nominalMm)!;

    HoleLimits? holeLimits;
    if (holeClass != null) {
      final holeResult = resolveHoleDeviations(
        nominalMm: nominalMm,
        primaryStep: primaryStep,
        intermediateStep: intermediateStep,
        holeClass: holeClass,
      );
      if (holeResult case Iso286Failure(:final error)) {
        return Iso286Failure(error);
      }
      holeLimits = _buildHoleLimits(
        nominalMm: nominalMm,
        holeClass: holeClass,
        pair: (holeResult as Iso286Success<DeviationPair>).value,
      );
    }

    ShaftLimits? shaftLimits;
    if (shaftClass != null) {
      final shaftResult = resolveShaftDeviations(
        nominalMm: nominalMm,
        primaryStep: primaryStep,
        intermediateStep: intermediateStep,
        shaftClass: shaftClass,
      );
      if (shaftResult case Iso286Failure(:final error)) {
        return Iso286Failure(error);
      }
      shaftLimits = _buildShaftLimits(
        nominalMm: nominalMm,
        shaftClass: shaftClass,
        pair: (shaftResult as Iso286Success<DeviationPair>).value,
      );
    }

    CombinedFit? combinedFit;
    if (holeLimits != null && shaftLimits != null) {
      combinedFit = _combineFit(hole: holeLimits, shaft: shaftLimits);
    }

    return Iso286Success(
      FitResult(
        nominalMm: nominalMm,
        primaryStep: primaryStep,
        intermediateStep: intermediateStep,
        hole: holeLimits,
        shaft: shaftLimits,
        combinedFit: combinedFit,
      ),
    );
  }

  /// Convenience wrapper accepting raw ISO designation strings (e.g. `'H7'`, `'g6'`).
  static Iso286Result<FitResult> calculateFitFromCodes({
    required double nominalMm,
    String? holeCode,
    String? shaftCode,
  }) {
    final diameterError = validateNominalDiameter(nominalMm);
    if (diameterError != null) {
      return Iso286Failure(diameterError);
    }

    HoleToleranceClass? holeClass;
    if (holeCode != null && holeCode.trim().isNotEmpty) {
      holeClass = HoleToleranceClass.tryParse(holeCode);
      if (holeClass == null) {
        return Iso286Failure(
          InvalidToleranceClassError(
            input: holeCode,
            message:
                'Invalid hole tolerance class "$holeCode". Expected an '
                'uppercase deviation letter (A–ZC) followed by an IT grade '
                '(01, 0, 1–18), e.g. H7.',
          ),
        );
      }
    }

    ShaftToleranceClass? shaftClass;
    if (shaftCode != null && shaftCode.trim().isNotEmpty) {
      shaftClass = ShaftToleranceClass.tryParse(shaftCode);
      if (shaftClass == null) {
        return Iso286Failure(
          InvalidToleranceClassError(
            input: shaftCode,
            message:
                'Invalid shaft tolerance class "$shaftCode". Expected a '
                'lowercase deviation letter (a–zc) followed by an IT grade '
                '(01, 0, 1–18), e.g. g6.',
          ),
        );
      }
    }

    return calculateFit(
      nominalMm: nominalMm,
      holeClass: holeClass,
      shaftClass: shaftClass,
    );
  }

  static HoleLimits _buildHoleLimits({
    required double nominalMm,
    required HoleToleranceClass holeClass,
    required DeviationPair pair,
  }) {
    final es = pair.upperMicrons;
    final ei = pair.lowerMicrons;
    return HoleLimits(
      nominalMm: nominalMm,
      toleranceClass: holeClass,
      upperDeviationMicrons: es,
      lowerDeviationMicrons: ei,
      maxLimit: _addMicronsToMm(nominalMm, es),
      minLimit: _addMicronsToMm(nominalMm, ei),
      meanTarget: _addMicronsToMm(nominalMm, (es + ei) / 2.0),
      toleranceWidth: es - ei,
    );
  }

  static ShaftLimits _buildShaftLimits({
    required double nominalMm,
    required ShaftToleranceClass shaftClass,
    required DeviationPair pair,
  }) {
    final es = pair.upperMicrons;
    final ei = pair.lowerMicrons;
    return ShaftLimits(
      nominalMm: nominalMm,
      toleranceClass: shaftClass,
      es: es,
      ei: ei,
      maxLimit: _addMicronsToMm(nominalMm, es),
      minLimit: _addMicronsToMm(nominalMm, ei),
      meanTarget: _addMicronsToMm(nominalMm, (es + ei) / 2.0),
      toleranceWidth: es - ei,
    );
  }

  static CombinedFit _combineFit({
    required HoleLimits hole,
    required ShaftLimits shaft,
  }) {
    final holeUpper = hole.upperDeviationMicrons; // ES
    final holeLower = hole.lowerDeviationMicrons; // EI
    final shaftUpper = shaft.es; // es
    final shaftLower = shaft.ei; // ei

    final minClearanceOrMaxInterference = holeLower - shaftUpper; // EI - es
    final maxClearanceOrMinInterference = holeUpper - shaftLower; // ES - ei

    final FitType fitType;
    if (holeLower >= shaftUpper) {
      fitType = FitType.clearance;
    } else if (holeUpper <= shaftLower) {
      fitType = FitType.interference;
    } else {
      fitType = FitType.transition;
    }

    return CombinedFit(
      fitType: fitType,
      minClearanceOrMaxInterference: minClearanceOrMaxInterference,
      maxClearanceOrMinInterference: maxClearanceOrMinInterference,
      fitTolerance: hole.toleranceWidth + shaft.toleranceWidth,
    );
  }

  /// Adds [microns] to [nominalMm] in micrometer space first to minimize
  /// IEEE-754 binary floating-point rounding drift.
  static double _addMicronsToMm(double nominalMm, double microns) =>
      (nominalMm * 1000.0 + microns) / 1000.0;
}
