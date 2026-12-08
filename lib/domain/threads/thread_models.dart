/// Thread standard families supported by the offline shop-floor catalog.
enum ThreadFamily {
  metricCoarse(
    code: 'M',
    label: 'Metric Coarse',
    shortLabel: 'M Coarse',
    standard: 'ISO 261 / ISO 965-1',
  ),
  metricFine(
    code: 'MF',
    label: 'Metric Fine',
    shortLabel: 'M Fine',
    standard: 'ISO 261 / ISO 965-1',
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
  npt(code: 'NPT', label: 'NPT', shortLabel: 'NPT', standard: 'ASME B1.20.1'),
  unc(code: 'UNC', label: 'UNC', shortLabel: 'UNC', standard: 'ASME B1.1 (2B)'),
  unf(code: 'UNF', label: 'UNF', shortLabel: 'UNF', standard: 'ASME B1.1 (2B)');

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

/// Predrill diameter specification with recommended drill size and ISO/ASME
/// allowable min–max core hole limits (mm).
class PredrillRange {
  const PredrillRange({
    required this.recommendedMm,
    required this.minMm,
    required this.maxMm,
  });

  /// Standard shop drill diameter (mm).
  final double recommendedMm;

  /// Minimum allowable predrill / core hole diameter per standard (mm).
  final double minMm;

  /// Maximum allowable predrill / core hole diameter per standard (mm).
  final double maxMm;
}

/// Internal pitch diameter tolerance limits (`D2 min – D2 max`, e.g. ISO 965-1 6H) (mm).
class PitchDiameterRange {
  const PitchDiameterRange({required this.minMm, required this.maxMm});

  final double minMm;
  final double maxMm;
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

/// Complete engineering specification for machining a standard screw or gas/pipe thread.
class ThreadSpec {
  const ThreadSpec({
    required this.designation,
    required this.family,
    required this.majorDiameterMm,
    required this.pitchMm,
    required this.pitchDiameterMm,
    required this.minorDiameterMm,
    required this.cutTapRange,
    required this.flankAngleDeg,
    required this.chamferDiameterMm,
    this.formTapRange,
    this.pitchDiameterRange,
    this.tpi,
    this.clearance,
    this.counterbore,
    this.taperRatio,
    this.toleranceClass,
  });

  /// Standard thread callout (e.g., `M8`, `M10×1.25`, `G 1/2"`, `R 1/4"`, `1/2" NPT`, `1/4"-20 UNC`).
  final String designation;

  /// Thread family classification.
  final ThreadFamily family;

  /// Nominal major diameter `d` (mm).
  final double majorDiameterMm;

  /// Thread pitch `P` (mm).
  final double pitchMm;

  /// Basic pitch diameter `d2` (mm) (at gauge plane for tapered threads).
  final double pitchDiameterMm;

  /// Basic internal minor diameter `D1` (mm).
  final double minorDiameterMm;

  /// Cutting-tap predrill specification (recommended drill + ISO/ASME min–max limits).
  final PredrillRange cutTapRange;

  /// Form / roll-tap predrill specification (recommended drill + DIN 2174 min–max limits).
  final PredrillRange? formTapRange;

  /// Internal pitch diameter tolerance band (e.g. `6H` `D2 min – D2 max`).
  final PitchDiameterRange? pitchDiameterRange;

  /// Threads per inch (for Whitworth/gas, NPT, and UNC/UNF threads).
  final double? tpi;

  /// Included thread flank angle in degrees (`60` for Metric/NPT/UN, `55` for BSPP/BSPT).
  final int flankAngleDeg;

  /// Recommended 90° lead-in chamfer / countersink diameter before tapping (mm).
  final double chamferDiameterMm;

  /// Clearance hole diameters (Fine / Medium / Coarse).
  final ClearanceHoleSizes? clearance;

  /// Socket head cap screw counterbore dimensions (DIN 974-1), when applicable.
  final CounterboreSpec? counterbore;

  /// Taper ratio description (e.g. `'1:16'`) for tapered pipe threads (`BSPT`, `NPT`).
  final String? taperRatio;

  /// Reference internal thread tolerance class (e.g., `'6H'`, `'2B'`, `'ISO 228-1'`).
  final String? toleranceClass;

  /// Recommended predrill diameter for cutting taps (mm).
  double get cutTapDrillMm => cutTapRange.recommendedMm;

  /// Recommended predrill diameter for roll/forming taps (mm), when applicable.
  double? get rollTapDrillMm => formTapRange?.recommendedMm;

  /// Standard designation string from the thread family.
  String get standard => family.standard;

  /// Whether this is a tapered pipe thread.
  bool get isTapered => taperRatio != null;

  /// Theoretical radial thread height `(d - D1) / 2` (mm).
  double get threadDepthMm => (majorDiameterMm - minorDiameterMm) / 2.0;

  /// Recommended minimum full thread engagement depth in steel (`1.0 × d`, rounded to 0.5 mm).
  double get minEngagementSteelMm => (majorDiameterMm * 2.0).ceil() / 2.0;

  /// Recommended minimum full thread engagement depth in aluminum (`1.5 × d`, rounded to 0.5 mm).
  double get minEngagementAluminumMm =>
      (majorDiameterMm * 1.5 * 2.0).ceil() / 2.0;

  /// Extra blind-hole drill depth past full thread for a bottoming tap (`~3 × P`, rounded to 0.5 mm).
  double get blindExtraBottomingMm => (pitchMm * 3.0 * 2.0).ceil() / 2.0;

  /// Extra blind-hole drill depth past full thread for a plug tap (`~5 × P`, rounded to 0.5 mm).
  double get blindExtraPlugMm => (pitchMm * 5.0 * 2.0).ceil() / 2.0;
}
