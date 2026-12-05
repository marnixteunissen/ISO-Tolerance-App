/// Authoritative ISO 286-1:2010 Tables 2–5 fundamental deviation tables and
/// limit-deviation resolution logic for holes (`A`–`ZC`) and shafts (`a`–`zc`)
/// across all nominal diameters `0 < D <= 500 mm`.
library;

import 'deviation_class.dart';
import 'iso286_error.dart';
import 'it_grade.dart';
import 'nominal_step.dart';

/// Resolved pair of upper and lower limit deviations in micrometers (`µm`).
final class DeviationPair {
  const DeviationPair({required this.upperMicrons, required this.lowerMicrons});

  /// Upper limit deviation (`ES` for holes, `es` for shafts) in micrometers.
  final double upperMicrons;

  /// Lower limit deviation (`EI` for holes, `ei` for shafts) in micrometers.
  final double lowerMicrons;

  /// Tolerance width `ES - EI` or `es - ei` in micrometers.
  double get toleranceWidthMicrons => upperMicrons - lowerMicrons;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeviationPair &&
          upperMicrons == other.upperMicrons &&
          lowerMicrons == other.lowerMicrons;

  @override
  int get hashCode => Object.hash(upperMicrons, lowerMicrons);

  @override
  String toString() =>
      'DeviationPair(upper: $upperMicrons µm, lower: $lowerMicrons µm)';
}

// ---------------------------------------------------------------------------
// ISO 286-1:2010 Table 4 — Shaft upper deviations `es` (µm) for `a`..`g`
// ---------------------------------------------------------------------------

/// `a` shaft upper deviations `es` (µm) across the 25 intermediate steps.
/// Note: Per ISO 286-1 Table 4 footnote a, `a` shall not be used for `D <= 1 mm`.
const List<double> _shaftAEs = <double>[
  -270,
  -270,
  -280,
  -290,
  -290,
  -300,
  -300,
  -310,
  -320,
  -340,
  -360,
  -380,
  -410,
  -460,
  -520,
  -580,
  -660,
  -740,
  -820,
  -920,
  -1050,
  -1200,
  -1350,
  -1500,
  -1650,
];

/// `b` shaft upper deviations `es` (µm) across the 25 intermediate steps.
/// Note: Per ISO 286-1 Table 4 footnote a, `b` shall not be used for `D <= 1 mm`.
const List<double> _shaftBEs = <double>[
  -140,
  -140,
  -150,
  -150,
  -150,
  -160,
  -160,
  -170,
  -180,
  -190,
  -200,
  -220,
  -240,
  -260,
  -280,
  -310,
  -340,
  -380,
  -420,
  -480,
  -540,
  -600,
  -680,
  -760,
  -840,
];

/// `c` shaft upper deviations `es` (µm) across the 25 intermediate steps.
const List<double> _shaftCEs = <double>[
  -60,
  -70,
  -80,
  -95,
  -95,
  -110,
  -110,
  -120,
  -130,
  -140,
  -150,
  -170,
  -180,
  -200,
  -210,
  -230,
  -240,
  -260,
  -280,
  -300,
  -330,
  -360,
  -400,
  -440,
  -480,
];

/// `cd` shaft upper deviations `es` (µm) across the 13 primary steps.
/// Defined only up to 50 mm in ISO 286-1:2010 Tables 2 and 4.
const List<double?> _shaftCdEs = <double?>[
  -34,
  -46,
  -56,
  -70,
  -85,
  -100,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
];

/// `d` shaft upper deviations `es` (µm) across the 13 primary steps.
const List<double> _shaftDEs = <double>[
  -20,
  -30,
  -40,
  -50,
  -65,
  -80,
  -100,
  -120,
  -145,
  -170,
  -190,
  -210,
  -230,
];

/// `e` shaft upper deviations `es` (µm) across the 13 primary steps.
const List<double> _shaftEEs = <double>[
  -14,
  -20,
  -25,
  -32,
  -40,
  -50,
  -60,
  -72,
  -85,
  -100,
  -110,
  -125,
  -135,
];

/// `ef` shaft upper deviations `es` (µm) across the 13 primary steps.
/// Defined only up to 50 mm in ISO 286-1:2010 Tables 2 and 4.
const List<double?> _shaftEfEs = <double?>[
  -10,
  -14,
  -18,
  -23,
  -28,
  -35,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
];

/// `f` shaft upper deviations `es` (µm) across the 13 primary steps.
const List<double> _shaftFEs = <double>[
  -6,
  -10,
  -13,
  -16,
  -20,
  -25,
  -30,
  -36,
  -43,
  -50,
  -56,
  -62,
  -68,
];

/// `fg` shaft upper deviations `es` (µm) across the 13 primary steps.
/// Defined only up to 50 mm in ISO 286-1:2010 Tables 2 and 4.
const List<double?> _shaftFgEs = <double?>[
  -4,
  -6,
  -8,
  -10,
  -12,
  -15,
  null,
  null,
  null,
  null,
  null,
  null,
  null,
];

/// `g` shaft upper deviations `es` (µm) across the 13 primary steps.
const List<double> _shaftGEs = <double>[
  -2,
  -4,
  -5,
  -6,
  -7,
  -9,
  -10,
  -12,
  -14,
  -15,
  -17,
  -18,
  -20,
];

// ---------------------------------------------------------------------------
// ISO 286-1:2010 Tables 2 & 4 — `J` (holes) and `j` (shafts)
// ---------------------------------------------------------------------------

/// `j5` and `j6` shaft lower deviations `ei` (µm) across the 13 primary steps.
const List<double> _shaftJ5J6Ei = <double>[
  -2,
  -2,
  -2,
  -3,
  -4,
  -5,
  -7,
  -9,
  -11,
  -13,
  -16,
  -18,
  -20,
];

/// `j7` shaft lower deviations `ei` (µm) across the 13 primary steps.
const List<double> _shaftJ7Ei = <double>[
  -4,
  -4,
  -5,
  -6,
  -8,
  -10,
  -12,
  -15,
  -18,
  -21,
  -26,
  -28,
  -32,
];

/// `j8` shaft lower deviation `ei` (µm) is defined only for `0 < D <= 3 mm`.
const double _shaftJ8UpTo3Ei = -6;

/// `J6` hole upper deviations `ES` (µm) across the 13 primary steps.
const List<double> _holeJ6Es = <double>[
  2,
  5,
  5,
  6,
  8,
  10,
  13,
  16,
  18,
  22,
  25,
  29,
  33,
];

/// `J7` hole upper deviations `ES` (µm) across the 13 primary steps.
const List<double> _holeJ7Es = <double>[
  4,
  6,
  8,
  10,
  12,
  14,
  18,
  22,
  26,
  30,
  36,
  39,
  43,
];

/// `J8` hole upper deviations `ES` (µm) across the 13 primary steps.
const List<double> _holeJ8Es = <double>[
  6,
  10,
  12,
  15,
  20,
  24,
  28,
  34,
  41,
  47,
  55,
  60,
  66,
];

// ---------------------------------------------------------------------------
// ISO 286-1:2010 Table 5 — Shaft lower deviations `ei` (µm) for `k`..`zc`
// ---------------------------------------------------------------------------

/// `k4`..`k7` shaft lower deviations `ei` (µm) across the 13 primary steps.
const List<double> _shaftK4ToK7Ei = <double>[
  0,
  1,
  1,
  1,
  2,
  2,
  2,
  3,
  3,
  4,
  4,
  4,
  5,
];

/// `m` shaft lower deviations `ei` (µm) across the 13 primary steps.
const List<double> _shaftMEi = <double>[
  2,
  4,
  6,
  7,
  8,
  9,
  11,
  13,
  15,
  17,
  20,
  21,
  23,
];

/// `n` shaft lower deviations `ei` (µm) across the 13 primary steps.
const List<double> _shaftNEi = <double>[
  4,
  8,
  10,
  12,
  15,
  17,
  20,
  23,
  27,
  31,
  34,
  37,
  40,
];

/// `p` shaft lower deviations `ei` (µm) across the 13 primary steps.
const List<double> _shaftPEi = <double>[
  6,
  12,
  15,
  18,
  22,
  26,
  32,
  37,
  43,
  50,
  56,
  62,
  68,
];

/// `r` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftREi = <double>[
  10,
  15,
  19,
  23,
  23,
  28,
  28,
  34,
  34,
  41,
  43,
  51,
  54,
  63,
  65,
  68,
  77,
  80,
  84,
  94,
  98,
  108,
  114,
  126,
  132,
];

/// `s` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftSEi = <double>[
  14,
  19,
  23,
  28,
  28,
  35,
  35,
  43,
  43,
  53,
  59,
  71,
  79,
  92,
  100,
  108,
  122,
  130,
  140,
  158,
  170,
  190,
  208,
  232,
  252,
];

/// `t` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
/// Defined only for `D > 24 mm` in ISO 286-1:2010 Tables 3 and 5.
const List<double?> _shaftTEi = <double?>[
  null,
  null,
  null,
  null,
  null,
  null,
  41,
  48,
  54,
  66,
  75,
  91,
  104,
  122,
  134,
  146,
  166,
  180,
  196,
  218,
  240,
  268,
  294,
  330,
  360,
];

/// `u` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftUEi = <double>[
  18,
  23,
  28,
  33,
  33,
  41,
  48,
  60,
  70,
  87,
  102,
  124,
  144,
  170,
  190,
  210,
  236,
  258,
  284,
  315,
  350,
  390,
  435,
  490,
  540,
];

/// `v` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
/// Defined only for `D > 14 mm` in ISO 286-1:2010 Tables 3 and 5.
const List<double?> _shaftVEi = <double?>[
  null,
  null,
  null,
  null,
  39,
  47,
  55,
  68,
  81,
  102,
  120,
  146,
  172,
  202,
  228,
  252,
  284,
  310,
  340,
  385,
  425,
  475,
  530,
  595,
  660,
];

/// `x` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftXEi = <double>[
  20,
  28,
  34,
  40,
  45,
  54,
  64,
  80,
  97,
  122,
  146,
  178,
  210,
  248,
  280,
  310,
  350,
  385,
  425,
  475,
  525,
  590,
  660,
  740,
  820,
];

/// `y` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
/// Defined only for `D > 18 mm` in ISO 286-1:2010 Tables 3 and 5.
const List<double?> _shaftYEi = <double?>[
  null,
  null,
  null,
  null,
  null,
  63,
  75,
  94,
  114,
  144,
  174,
  214,
  254,
  300,
  340,
  380,
  425,
  470,
  520,
  580,
  650,
  730,
  820,
  920,
  1000,
];

/// `z` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftZEi = <double>[
  26,
  35,
  42,
  50,
  60,
  73,
  88,
  112,
  136,
  172,
  210,
  258,
  310,
  365,
  415,
  465,
  520,
  575,
  640,
  710,
  790,
  900,
  1000,
  1100,
  1250,
];

/// `za` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftZaEi = <double>[
  32,
  42,
  52,
  64,
  77,
  98,
  118,
  148,
  180,
  226,
  274,
  335,
  400,
  470,
  535,
  600,
  670,
  740,
  820,
  920,
  1000,
  1150,
  1300,
  1450,
  1600,
];

/// `zb` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftZbEi = <double>[
  40,
  50,
  67,
  90,
  108,
  136,
  160,
  200,
  242,
  300,
  360,
  445,
  525,
  620,
  700,
  780,
  880,
  960,
  1050,
  1200,
  1300,
  1500,
  1650,
  1850,
  2100,
];

/// `zc` shaft lower deviations `ei` (µm) across the 25 intermediate steps.
const List<double> _shaftZcEi = <double>[
  60,
  80,
  97,
  130,
  150,
  188,
  218,
  274,
  325,
  405,
  480,
  585,
  690,
  800,
  900,
  1000,
  1150,
  1250,
  1350,
  1550,
  1700,
  1900,
  2100,
  2400,
  2600,
];

/// Resolves the upper (`es`) and lower (`ei`) limit deviations in micrometers
/// for a shaft tolerance class per ISO 286-1:2010 Tables 1, 4, and 5.
Iso286Result<DeviationPair> resolveShaftDeviations({
  required double nominalMm,
  required NominalSizeStep primaryStep,
  required NominalSizeStep intermediateStep,
  required ShaftToleranceClass shaftClass,
}) {
  final grade = shaftClass.grade;
  final designation = shaftClass.designation;

  // ISO 286-1 Table 1 footnote: IT14..IT18 shall not be used for D <= 1 mm.
  if (nominalMm <= 1.0 && grade.gradeNumber >= 14) {
    return Iso286Failure(
      UnsupportedToleranceCombinationError(
        nominalMm: nominalMm,
        designation: designation,
        message:
            'Standard tolerance grades IT14 to IT18 are not permitted for '
            'nominal sizes <= 1 mm per ISO 286-1.',
      ),
    );
  }

  final it = standardToleranceForStepMicrons(primaryStep, grade);
  final pIdx = primaryStep.index;
  final sIdx = intermediateStep.index;

  switch (shaftClass.deviation) {
    case ShaftDeviation.a:
      if (nominalMm <= 1.0) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation a is not permitted for nominal sizes '
          '<= 1 mm per ISO 286-1.',
        );
      }
      final es = _shaftAEs[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.b:
      if (nominalMm <= 1.0) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation b is not permitted for nominal sizes '
          '<= 1 mm per ISO 286-1.',
        );
      }
      final es = _shaftBEs[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.c:
      final es = _shaftCEs[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.cd:
      final es = _shaftCdEs[pIdx];
      if (es == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation cd is defined only for nominal sizes '
          '<= 50 mm per ISO 286-1.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.d:
      final es = _shaftDEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.e:
      final es = _shaftEEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.ef:
      final es = _shaftEfEs[pIdx];
      if (es == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation ef is defined only for nominal sizes '
          '<= 50 mm per ISO 286-1.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.f:
      final es = _shaftFEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.fg:
      final es = _shaftFgEs[pIdx];
      if (es == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation fg is defined only for nominal sizes '
          '<= 50 mm per ISO 286-1.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.g:
      final es = _shaftGEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case ShaftDeviation.h:
      return Iso286Success(DeviationPair(upperMicrons: 0.0, lowerMicrons: -it));

    case ShaftDeviation.js:
      // ISO 286-1:2010 / ISO 286-2:2010: exact symmetric ±IT/2.
      final half = it / 2.0;
      return Iso286Success(
        DeviationPair(upperMicrons: half, lowerMicrons: -half),
      );

    case ShaftDeviation.j:
      final double ei;
      if (grade == ItGrade.it5 || grade == ItGrade.it6) {
        ei = _shaftJ5J6Ei[pIdx];
      } else if (grade == ItGrade.it7) {
        ei = _shaftJ7Ei[pIdx];
      } else if (grade == ItGrade.it8 && pIdx == 0) {
        ei = _shaftJ8UpTo3Ei;
      } else {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation j is defined only for j5, j6, j7 '
          '(and j8 for nominal sizes <= 3 mm) per ISO 286-1 Table 4.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.k:
      final ei = (grade.gradeNumber >= 4 && grade.gradeNumber <= 7)
          ? _shaftK4ToK7Ei[pIdx]
          : 0.0;
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.m:
      final ei = _shaftMEi[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.n:
      final ei = _shaftNEi[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.p:
      final ei = _shaftPEi[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.r:
      final ei = _shaftREi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.s:
      final ei = _shaftSEi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.t:
      final ei = _shaftTEi[sIdx];
      if (ei == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation t is defined only for nominal sizes '
          '> 24 mm per ISO 286-1 Table 5.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.u:
      final ei = _shaftUEi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.v:
      final ei = _shaftVEi[sIdx];
      if (ei == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation v is defined only for nominal sizes '
          '> 14 mm per ISO 286-1 Table 5.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.x:
      final ei = _shaftXEi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.y:
      final ei = _shaftYEi[sIdx];
      if (ei == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Shaft fundamental deviation y is defined only for nominal sizes '
          '> 18 mm per ISO 286-1 Table 5.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.z:
      final ei = _shaftZEi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.za:
      final ei = _shaftZaEi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.zb:
      final ei = _shaftZbEi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case ShaftDeviation.zc:
      final ei = _shaftZcEi[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );
  }
}

/// Resolves the upper (`ES`) and lower (`EI`) limit deviations in micrometers
/// for a hole tolerance class per ISO 286-1:2010 Tables 1, 2, and 3.
Iso286Result<DeviationPair> resolveHoleDeviations({
  required double nominalMm,
  required NominalSizeStep primaryStep,
  required NominalSizeStep intermediateStep,
  required HoleToleranceClass holeClass,
}) {
  final grade = holeClass.grade;
  final designation = holeClass.designation;

  // ISO 286-1 Table 1 footnote: IT14..IT18 shall not be used for D <= 1 mm.
  if (nominalMm <= 1.0 && grade.gradeNumber >= 14) {
    return _unsupported(
      nominalMm,
      designation,
      'Standard tolerance grades IT14 to IT18 are not permitted for '
      'nominal sizes <= 1 mm per ISO 286-1.',
    );
  }

  final it = standardToleranceForStepMicrons(primaryStep, grade);
  final pIdx = primaryStep.index;
  final sIdx = intermediateStep.index;

  switch (holeClass.deviation) {
    case HoleDeviation.a:
      if (nominalMm <= 1.0) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation A is not permitted for nominal sizes '
          '<= 1 mm per ISO 286-1.',
        );
      }
      final ei = -_shaftAEs[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.b:
      if (nominalMm <= 1.0) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation B is not permitted for nominal sizes '
          '<= 1 mm per ISO 286-1.',
        );
      }
      final ei = -_shaftBEs[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.c:
      final ei = -_shaftCEs[sIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.cd:
      final shaftEs = _shaftCdEs[pIdx];
      if (shaftEs == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation CD is defined only for nominal sizes '
          '<= 50 mm per ISO 286-1.',
        );
      }
      final ei = -shaftEs;
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.d:
      final ei = -_shaftDEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.e:
      final ei = -_shaftEEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.ef:
      final shaftEs = _shaftEfEs[pIdx];
      if (shaftEs == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation EF is defined only for nominal sizes '
          '<= 50 mm per ISO 286-1.',
        );
      }
      final ei = -shaftEs;
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.f:
      final ei = -_shaftFEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.fg:
      final shaftEs = _shaftFgEs[pIdx];
      if (shaftEs == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation FG is defined only for nominal sizes '
          '<= 50 mm per ISO 286-1.',
        );
      }
      final ei = -shaftEs;
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.g:
      final ei = -_shaftGEs[pIdx];
      return Iso286Success(
        DeviationPair(upperMicrons: ei + it, lowerMicrons: ei),
      );

    case HoleDeviation.h:
      return Iso286Success(DeviationPair(upperMicrons: it, lowerMicrons: 0.0));

    case HoleDeviation.js:
      // ISO 286-1:2010 / ISO 286-2:2010: exact symmetric ±IT/2.
      final half = it / 2.0;
      return Iso286Success(
        DeviationPair(upperMicrons: half, lowerMicrons: -half),
      );

    case HoleDeviation.j:
      final double es;
      if (grade == ItGrade.it6) {
        es = _holeJ6Es[pIdx];
      } else if (grade == ItGrade.it7) {
        es = _holeJ7Es[pIdx];
      } else if (grade == ItGrade.it8) {
        es = _holeJ8Es[pIdx];
      } else {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation J is defined only for J6, J7, and J8 '
          'per ISO 286-1 Table 2.',
        );
      }
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case HoleDeviation.k:
      // ISO 286-1:2010 / Cor 1:2013 Figure 8 & Table 2:
      // - K01..K3 (all sizes <= 500 mm), K4..K8 (D <= 3 mm), and K9..K18: ES = 0.
      // - K4..K8 for 3 < D <= 500 mm: ES = -ei(k4..k7) + Δ.
      final double es;
      if (grade.gradeNumber < 4 || grade.gradeNumber > 8 || pIdx == 0) {
        es = 0.0;
      } else {
        final delta = deltaValueForStepMicrons(primaryStep, grade);
        es = -_shaftK4ToK7Ei[pIdx] + delta;
      }
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case HoleDeviation.m:
      final double es;
      // ISO 286-1:2010 Table 2 footnote b: special case for M6 in (250, 315].
      if (grade == ItGrade.it6 && pIdx == 10) {
        es = -9.0;
      } else if (grade.gradeNumber <= 8) {
        final delta = deltaValueForStepMicrons(primaryStep, grade);
        es = -_shaftMEi[pIdx] + delta;
      } else {
        es = -_shaftMEi[pIdx];
      }
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case HoleDeviation.n:
      final double es;
      if (grade.gradeNumber <= 8) {
        final delta = deltaValueForStepMicrons(primaryStep, grade);
        es = -_shaftNEi[pIdx] + delta;
      } else {
        // ISO 286-1:2010 Table 3 footnote b: N > IT8 not used for D <= 1 mm.
        if (nominalMm <= 1.0) {
          return _unsupported(
            nominalMm,
            designation,
            'Hole fundamental deviation N for grades above IT8 is not '
            'permitted for nominal sizes <= 1 mm per ISO 286-1 Table 3.',
          );
        }
        // For 1 < D <= 3 mm, ES = -4 µm; for 3 < D <= 500 mm, ES = 0 µm.
        es = pIdx == 0 ? -_shaftNEi[0] : 0.0;
      }
      return Iso286Success(
        DeviationPair(upperMicrons: es, lowerMicrons: es - it),
      );

    case HoleDeviation.p:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftPEi[pIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.r:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftREi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.s:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftSEi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.t:
      final shaftEi = _shaftTEi[sIdx];
      if (shaftEi == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation T is defined only for nominal sizes '
          '> 24 mm per ISO 286-1 Table 3.',
        );
      }
      return _holeInterferenceBand(
        baseNegativeDeviation: -shaftEi,
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.u:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftUEi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.v:
      final shaftEi = _shaftVEi[sIdx];
      if (shaftEi == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation V is defined only for nominal sizes '
          '> 14 mm per ISO 286-1 Table 3.',
        );
      }
      return _holeInterferenceBand(
        baseNegativeDeviation: -shaftEi,
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.x:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftXEi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.y:
      final shaftEi = _shaftYEi[sIdx];
      if (shaftEi == null) {
        return _unsupported(
          nominalMm,
          designation,
          'Hole fundamental deviation Y is defined only for nominal sizes '
          '> 18 mm per ISO 286-1 Table 3.',
        );
      }
      return _holeInterferenceBand(
        baseNegativeDeviation: -shaftEi,
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.z:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftZEi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.za:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftZaEi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.zb:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftZbEi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );

    case HoleDeviation.zc:
      return _holeInterferenceBand(
        baseNegativeDeviation: -_shaftZcEi[sIdx],
        primaryStep: primaryStep,
        grade: grade,
        it: it,
      );
  }
}

/// Applies the ISO 286-1 Table 3 rule for holes `P` through `ZC`:
/// - For grades `<= IT7`: `ES = -ei_shaft + Δ` (with `Δ = 0` for `D <= 3 mm`
///   or grades finer than `IT3`).
/// - For grades `> IT7`: `ES = -ei_shaft`.
Iso286Success<DeviationPair> _holeInterferenceBand({
  required double baseNegativeDeviation,
  required NominalSizeStep primaryStep,
  required ItGrade grade,
  required double it,
}) {
  final delta = grade.gradeNumber <= 7
      ? deltaValueForStepMicrons(primaryStep, grade)
      : 0.0;
  final es = baseNegativeDeviation + delta;
  return Iso286Success(DeviationPair(upperMicrons: es, lowerMicrons: es - it));
}

Iso286Failure<DeviationPair> _unsupported(
  double nominalMm,
  String designation,
  String message,
) => Iso286Failure(
  UnsupportedToleranceCombinationError(
    nominalMm: nominalMm,
    designation: designation,
    message: message,
  ),
);
