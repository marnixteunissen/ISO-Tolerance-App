/// Thread standard families supported by the offline shop-floor catalog.
enum ThreadFamily {
  metricCoarse(
    code: 'M',
    label: 'Metric Coarse',
    shortLabel: 'M Coarse',
    standard: 'ISO 261 / DIN 13-1',
  ),
  metricFine(
    code: 'MF',
    label: 'Metric Fine',
    shortLabel: 'M Fine',
    standard: 'ISO 261 / DIN 13',
  ),
  bspp(
    code: 'G',
    label: 'BSPP (G)',
    shortLabel: 'BSPP (G)',
    standard: 'ISO 228-1',
  ),
  bspt(
    code: 'R',
    label: 'BSPT (R)',
    shortLabel: 'BSPT (R)',
    standard: 'ISO 7-1',
  ),
  npt(code: 'NPT', label: 'NPT', shortLabel: 'NPT', standard: 'ASME B1.20.1');

  const ThreadFamily({
    required this.code,
    required this.label,
    required this.shortLabel,
    required this.standard,
  });

  final String code;
  final String label;
  final String shortLabel;
  final String standard;
}

/// Through-hole clearance diameters per ISO 273 / DIN EN 20273 (mm).
class ClearanceHoleSizes {
  const ClearanceHoleSizes({
    this.fineMm,
    required this.mediumMm,
    this.coarseMm,
  });

  /// Fine clearance series (`f`, tight fit).
  final double? fineMm;

  /// Medium clearance series (`m`, standard general purpose).
  final double mediumMm;

  /// Coarse clearance series (`c`, generous clearance).
  final double? coarseMm;
}

/// Socket head cap screw counterbore dimensions per DIN 974-1 / ISO 4762 (mm).
class CounterboreSpec {
  const CounterboreSpec({required this.diameterMm, required this.depthMm});

  final double diameterMm;
  final double depthMm;
}

/// Complete engineering specification for a standard screw or gas/pipe thread.
class ThreadSpec {
  const ThreadSpec({
    required this.designation,
    required this.family,
    required this.majorDiameterMm,
    required this.pitchMm,
    required this.pitchDiameterMm,
    required this.minorDiameterMm,
    required this.cutTapDrillMm,
    required this.flankAngleDeg,
    this.rollTapDrillMm,
    this.tpi,
    this.clearance,
    this.counterbore,
    this.taperRatio,
  });

  /// Standard thread callout (e.g., `M8`, `M10×1.25`, `G 1/2"`, `R 1/4"`, `1/2" NPT`).
  final String designation;

  /// Thread family classification.
  final ThreadFamily family;

  /// Nominal major diameter `d` (mm).
  final double majorDiameterMm;

  /// Thread pitch `P` (mm).
  final double pitchMm;

  /// Pitch diameter `d2` (mm) (at gauge plane for tapered threads).
  final double pitchDiameterMm;

  /// Internal minor diameter `D1` (mm).
  final double minorDiameterMm;

  /// Recommended predrill diameter for cutting taps (mm).
  final double cutTapDrillMm;

  /// Recommended predrill diameter for roll/forming taps (mm), when applicable.
  final double? rollTapDrillMm;

  /// Threads per inch (for Whitworth/gas and NPT pipe threads).
  final double? tpi;

  /// Included thread flank angle in degrees (`60` for Metric/NPT, `55` for BSPP/BSPT).
  final int flankAngleDeg;

  /// Clearance hole diameters (Fine / Medium / Coarse).
  final ClearanceHoleSizes? clearance;

  /// Socket head cap screw counterbore dimensions (DIN 974-1), when applicable.
  final CounterboreSpec? counterbore;

  /// Taper ratio description (e.g. `'1:16'`) for tapered pipe threads (`BSPT`, `NPT`).
  final String? taperRatio;

  /// Standard designation string from the thread family.
  String get standard => family.standard;

  /// Whether this is a tapered pipe thread.
  bool get isTapered => taperRatio != null;

  /// Theoretical radial thread height `(d - D1) / 2` (mm).
  double get threadDepthMm => (majorDiameterMm - minorDiameterMm) / 2.0;
}
