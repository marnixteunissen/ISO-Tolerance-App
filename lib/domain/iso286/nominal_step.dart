/// ISO 286-1 nominal size steps (0 < D <= 500 mm) and standard tolerance factor.
library;

import 'dart:math' as math;

/// Minimum supported nominal diameter (exclusive): `D > 0 mm`.
const double iso286MinNominalExclusiveMm = 0.0;

/// Maximum supported nominal diameter (inclusive): `D <= 500 mm`.
const double iso286MaxNominalInclusiveMm = 500.0;

/// Represents an ISO 286-1 nominal diameter interval `(minExclusiveMm, maxInclusiveMm]`.
final class NominalSizeStep {
  const NominalSizeStep({
    required this.index,
    required this.minExclusiveMm,
    required this.maxInclusiveMm,
    this.geometricMinMm,
  });

  /// Zero-based index within the primary or intermediate step list.
  final int index;

  /// Lower bound of the interval in millimeters (exclusive).
  final double minExclusiveMm;

  /// Upper bound of the interval in millimeters (inclusive).
  final double maxInclusiveMm;

  /// Optional override for the lower bound used to compute geometric mean
  /// diameter.
  ///
  /// Per ISO 286-1 Annex A, the first step `(0, 3]` uses `1 mm` as the lower
  /// boundary for `D_geom = sqrt(1 * 3)` so the geometric mean is non-zero.
  final double? geometricMinMm;

  /// Returns `true` if [nominalMm] belongs to `(minExclusiveMm, maxInclusiveMm]`.
  bool contains(double nominalMm) =>
      nominalMm > minExclusiveMm && nominalMm <= maxInclusiveMm;

  /// Geometric mean diameter `D_geom = sqrt(D_min * D_max)` in millimeters.
  double get geometricMeanMm {
    final effectiveMin = geometricMinMm ?? minExclusiveMm;
    return math.sqrt(effectiveMin * maxInclusiveMm);
  }

  /// ISO 286-1 standard tolerance factor `i` in micrometers (`0 < D <= 500 mm`):
  ///
  /// `i = 0.45 * cbrt(D_geom) + 0.001 * D_geom`
  double get standardToleranceFactorMicrons {
    final d = geometricMeanMm;
    return 0.45 * math.pow(d, 1.0 / 3.0) + 0.001 * d;
  }

  /// Human-readable range label (e.g. `> 18 to 30 mm` or `≤ 3 mm`).
  String get label => minExclusiveMm == 0
      ? '≤ ${maxInclusiveMm.toStringAsFixed(0)} mm'
      : '> ${minExclusiveMm.toStringAsFixed(0)} to '
            '${maxInclusiveMm.toStringAsFixed(0)} mm';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NominalSizeStep &&
          index == other.index &&
          minExclusiveMm == other.minExclusiveMm &&
          maxInclusiveMm == other.maxInclusiveMm;

  @override
  int get hashCode => Object.hash(index, minExclusiveMm, maxInclusiveMm);

  @override
  String toString() => 'NominalSizeStep($label)';
}

/// All 13 primary ISO 286-1 nominal diameter steps up to 500 mm.
///
/// Used for standard tolerance grades (`IT01`–`IT18`), `Delta` values, and
/// fundamental deviations whose values do not split at intermediate sub-steps.
const List<NominalSizeStep> iso286PrimarySteps = <NominalSizeStep>[
  NominalSizeStep(
    index: 0,
    minExclusiveMm: 0,
    maxInclusiveMm: 3,
    geometricMinMm: 1,
  ),
  NominalSizeStep(index: 1, minExclusiveMm: 3, maxInclusiveMm: 6),
  NominalSizeStep(index: 2, minExclusiveMm: 6, maxInclusiveMm: 10),
  NominalSizeStep(index: 3, minExclusiveMm: 10, maxInclusiveMm: 18),
  NominalSizeStep(index: 4, minExclusiveMm: 18, maxInclusiveMm: 30),
  NominalSizeStep(index: 5, minExclusiveMm: 30, maxInclusiveMm: 50),
  NominalSizeStep(index: 6, minExclusiveMm: 50, maxInclusiveMm: 80),
  NominalSizeStep(index: 7, minExclusiveMm: 80, maxInclusiveMm: 120),
  NominalSizeStep(index: 8, minExclusiveMm: 120, maxInclusiveMm: 180),
  NominalSizeStep(index: 9, minExclusiveMm: 180, maxInclusiveMm: 250),
  NominalSizeStep(index: 10, minExclusiveMm: 250, maxInclusiveMm: 315),
  NominalSizeStep(index: 11, minExclusiveMm: 315, maxInclusiveMm: 400),
  NominalSizeStep(index: 12, minExclusiveMm: 400, maxInclusiveMm: 500),
];

/// All 25 intermediate ISO 286-1 nominal diameter steps up to 500 mm.
///
/// Used for Tables 2–5 fundamental deviations (`a`–`c`, `A`–`C`, `r`–`zc`,
/// `R`–`ZC`), where ISO 286-1 subdivides primary steps above 10 mm.
const List<NominalSizeStep> iso286IntermediateSteps = <NominalSizeStep>[
  NominalSizeStep(
    index: 0,
    minExclusiveMm: 0,
    maxInclusiveMm: 3,
    geometricMinMm: 1,
  ),
  NominalSizeStep(index: 1, minExclusiveMm: 3, maxInclusiveMm: 6),
  NominalSizeStep(index: 2, minExclusiveMm: 6, maxInclusiveMm: 10),
  NominalSizeStep(index: 3, minExclusiveMm: 10, maxInclusiveMm: 14),
  NominalSizeStep(index: 4, minExclusiveMm: 14, maxInclusiveMm: 18),
  NominalSizeStep(index: 5, minExclusiveMm: 18, maxInclusiveMm: 24),
  NominalSizeStep(index: 6, minExclusiveMm: 24, maxInclusiveMm: 30),
  NominalSizeStep(index: 7, minExclusiveMm: 30, maxInclusiveMm: 40),
  NominalSizeStep(index: 8, minExclusiveMm: 40, maxInclusiveMm: 50),
  NominalSizeStep(index: 9, minExclusiveMm: 50, maxInclusiveMm: 65),
  NominalSizeStep(index: 10, minExclusiveMm: 65, maxInclusiveMm: 80),
  NominalSizeStep(index: 11, minExclusiveMm: 80, maxInclusiveMm: 100),
  NominalSizeStep(index: 12, minExclusiveMm: 100, maxInclusiveMm: 120),
  NominalSizeStep(index: 13, minExclusiveMm: 120, maxInclusiveMm: 140),
  NominalSizeStep(index: 14, minExclusiveMm: 140, maxInclusiveMm: 160),
  NominalSizeStep(index: 15, minExclusiveMm: 160, maxInclusiveMm: 180),
  NominalSizeStep(index: 16, minExclusiveMm: 180, maxInclusiveMm: 200),
  NominalSizeStep(index: 17, minExclusiveMm: 200, maxInclusiveMm: 225),
  NominalSizeStep(index: 18, minExclusiveMm: 225, maxInclusiveMm: 250),
  NominalSizeStep(index: 19, minExclusiveMm: 250, maxInclusiveMm: 280),
  NominalSizeStep(index: 20, minExclusiveMm: 280, maxInclusiveMm: 315),
  NominalSizeStep(index: 21, minExclusiveMm: 315, maxInclusiveMm: 355),
  NominalSizeStep(index: 22, minExclusiveMm: 355, maxInclusiveMm: 400),
  NominalSizeStep(index: 23, minExclusiveMm: 400, maxInclusiveMm: 450),
  NominalSizeStep(index: 24, minExclusiveMm: 450, maxInclusiveMm: 500),
];

/// Returns the primary ISO 286 nominal step containing [nominalMm], or `null`
/// if [nominalMm] is outside `0 < D <= 500 mm`.
NominalSizeStep? findPrimaryStep(double nominalMm) {
  if (!nominalMm.isFinite ||
      nominalMm <= iso286MinNominalExclusiveMm ||
      nominalMm > iso286MaxNominalInclusiveMm) {
    return null;
  }
  for (final step in iso286PrimarySteps) {
    if (step.contains(nominalMm)) {
      return step;
    }
  }
  return null;
}

/// Returns the intermediate ISO 286 nominal step containing [nominalMm], or
/// `null` if [nominalMm] is outside `0 < D <= 500 mm`.
NominalSizeStep? findIntermediateStep(double nominalMm) {
  if (!nominalMm.isFinite ||
      nominalMm <= iso286MinNominalExclusiveMm ||
      nominalMm > iso286MaxNominalInclusiveMm) {
    return null;
  }
  for (final step in iso286IntermediateSteps) {
    if (step.contains(nominalMm)) {
      return step;
    }
  }
  return null;
}
