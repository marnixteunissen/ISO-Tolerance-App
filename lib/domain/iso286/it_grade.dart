/// ISO 286-1:2010 standard tolerance grades (`IT01`, `IT0`, `IT1`..`IT18`)
/// and exact ISO 286-1 Table 1 / ISO 286-2 rounded values in micrometers.
library;

import 'nominal_step.dart';

/// All 20 ISO 286-1 standard tolerance grades from `IT01` to `IT18`.
enum ItGrade {
  it01('01', -1),
  it0('0', 0),
  it1('1', 1),
  it2('2', 2),
  it3('3', 3),
  it4('4', 4),
  it5('5', 5),
  it6('6', 6),
  it7('7', 7),
  it8('8', 8),
  it9('9', 9),
  it10('10', 10),
  it11('11', 11),
  it12('12', 12),
  it13('13', 13),
  it14('14', 14),
  it15('15', 15),
  it16('16', 16),
  it17('17', 17),
  it18('18', 18);

  const ItGrade(this.code, this.gradeNumber);

  /// Designation suffix used in tolerance classes (e.g. `'01'`, `'0'`, `'7'`).
  final String code;

  /// Numeric ordering (`-1` for `IT01`, `0` for `IT0`, `1..18` for `IT1..IT18`).
  final int gradeNumber;

  /// Full ISO grade label (e.g. `'IT01'`, `'IT7'`).
  String get label => 'IT$code';

  /// Parses an IT grade from its code (`'01'`, `'0'`, `'1'`..`'18'`) or label
  /// (`'IT01'`..`'IT18'`), returning `null` if invalid.
  static ItGrade? tryParse(String raw) {
    final normalized = raw.trim().toUpperCase();
    final stripped = normalized.startsWith('IT')
        ? normalized.substring(2)
        : normalized;
    for (final grade in ItGrade.values) {
      if (grade.code == stripped) {
        return grade;
      }
    }
    return null;
  }
}

/// Authoritative ISO 286-1:2010 Table 1 standard tolerance values in
/// micrometers (`µm`) for all 13 primary steps (`0 < D <= 500 mm`) and all
/// 20 IT grades (`IT01`, `IT0`, `IT1`–`IT18`).
///
/// ISO 286-1 explicitly notes that while IT5–IT18 derive from multiples of `i`
/// and IT01–IT1 from linear formulas, the rounded tabulated values in Table 1
/// are authoritative for ISO 286-2 compliance.
const List<List<double>> _iso286ItTableMicrons = <List<double>>[
  // 0: (0, 3]
  [
    0.3,
    0.5,
    0.8,
    1.2,
    2,
    3,
    4,
    6,
    10,
    14,
    25,
    40,
    60,
    100,
    140,
    250,
    400,
    600,
    1000,
    1400,
  ],
  // 1: (3, 6]
  [
    0.4,
    0.6,
    1,
    1.5,
    2.5,
    4,
    5,
    8,
    12,
    18,
    30,
    48,
    75,
    120,
    180,
    300,
    480,
    750,
    1200,
    1800,
  ],
  // 2: (6, 10]
  [
    0.4,
    0.6,
    1,
    1.5,
    2.5,
    4,
    6,
    9,
    15,
    22,
    36,
    58,
    90,
    150,
    220,
    360,
    580,
    900,
    1500,
    2200,
  ],
  // 3: (10, 18]
  [
    0.5,
    0.8,
    1.2,
    2,
    3,
    5,
    8,
    11,
    18,
    27,
    43,
    70,
    110,
    180,
    270,
    430,
    700,
    1100,
    1800,
    2700,
  ],
  // 4: (18, 30]
  [
    0.6,
    1,
    1.5,
    2.5,
    4,
    6,
    9,
    13,
    21,
    33,
    52,
    84,
    130,
    210,
    330,
    520,
    840,
    1300,
    2100,
    3300,
  ],
  // 5: (30, 50]
  [
    0.6,
    1,
    1.5,
    2.5,
    4,
    7,
    11,
    16,
    25,
    39,
    62,
    100,
    160,
    250,
    390,
    620,
    1000,
    1600,
    2500,
    3900,
  ],
  // 6: (50, 80]
  [
    0.8,
    1.2,
    2,
    3,
    5,
    8,
    13,
    19,
    30,
    46,
    74,
    120,
    190,
    300,
    460,
    740,
    1200,
    1900,
    3000,
    4600,
  ],
  // 7: (80, 120]
  [
    1,
    1.5,
    2.5,
    4,
    6,
    10,
    15,
    22,
    35,
    54,
    87,
    140,
    220,
    350,
    540,
    870,
    1400,
    2200,
    3500,
    5400,
  ],
  // 8: (120, 180]
  [
    1.2,
    2,
    3.5,
    5,
    8,
    12,
    18,
    25,
    40,
    63,
    100,
    160,
    250,
    400,
    630,
    1000,
    1600,
    2500,
    4000,
    6300,
  ],
  // 9: (180, 250]
  [
    2,
    3,
    4.5,
    7,
    10,
    14,
    20,
    29,
    46,
    72,
    115,
    185,
    290,
    460,
    720,
    1150,
    1850,
    2900,
    4600,
    7200,
  ],
  // 10: (250, 315]
  [
    2.5,
    4,
    6,
    8,
    12,
    16,
    23,
    32,
    52,
    81,
    130,
    210,
    320,
    520,
    810,
    1300,
    2100,
    3200,
    5200,
    8100,
  ],
  // 11: (315, 400]
  [
    3,
    5,
    7,
    9,
    13,
    18,
    25,
    36,
    57,
    89,
    140,
    230,
    360,
    570,
    890,
    1400,
    2300,
    3600,
    5700,
    8900,
  ],
  // 12: (400, 500]
  [
    4,
    6,
    8,
    10,
    15,
    20,
    27,
    40,
    63,
    97,
    155,
    250,
    400,
    630,
    970,
    1550,
    2500,
    4000,
    6300,
    9700,
  ],
];

/// ISO 286-1 Annex A multipliers of standard tolerance factor `i` for grades
/// `IT5` through `IT18`.
const Map<ItGrade, double> iso286ToleranceMultipliers = <ItGrade, double>{
  ItGrade.it5: 7,
  ItGrade.it6: 10,
  ItGrade.it7: 16,
  ItGrade.it8: 25,
  ItGrade.it9: 40,
  ItGrade.it10: 64,
  ItGrade.it11: 100,
  ItGrade.it12: 160,
  ItGrade.it13: 250,
  ItGrade.it14: 400,
  ItGrade.it15: 640,
  ItGrade.it16: 1000,
  ItGrade.it17: 1600,
  ItGrade.it18: 2500,
};

/// Returns the authoritative ISO 286-1:2010 Table 1 standard tolerance value
/// in micrometers (`µm`) for [primaryStep] and [grade].
double standardToleranceForStepMicrons(
  NominalSizeStep primaryStep,
  ItGrade grade,
) => _iso286ItTableMicrons[primaryStep.index][grade.index];

/// Returns the unrounded ISO 286-1 formula value in micrometers (`µm`) for
/// grades that have an explicit formula (`IT01`, `IT0`, `IT1`, and `IT5`–`IT18`),
/// or `null` for `IT2`–`IT4` (which ISO 286-1 defines by geometric interpolation
/// between `IT1` and `IT5`).
double? unroundedFormulaToleranceMicrons(
  NominalSizeStep primaryStep,
  ItGrade grade,
) {
  final d = primaryStep.geometricMeanMm;
  switch (grade) {
    case ItGrade.it01:
      return 0.3 + 0.008 * d;
    case ItGrade.it0:
      return 0.5 + 0.012 * d;
    case ItGrade.it1:
      return 0.8 + 0.020 * d;
    case ItGrade.it2:
    case ItGrade.it3:
    case ItGrade.it4:
      return null;
    default:
      final multiplier = iso286ToleranceMultipliers[grade]!;
      return multiplier * primaryStep.standardToleranceFactorMicrons;
  }
}

/// Returns the ISO 286-1:2010 Table 3 `Delta` (`Δ`) value in micrometers (`µm`)
/// for hole classes `K`, `M`, `N` (grades `IT3`–`IT8`) and `P`–`ZC`
/// (grades `IT3`–`IT7`).
///
/// Per ISO 286-1:2010 Section 4.3.2.5 and Table 3:
/// - For nominal sizes `<= 3 mm`, `Δ = 0`.
/// - For nominal sizes `> 3 mm` and `IT3 <= grade <= IT8`,
///   `Δ(ITn) = IT(n) - IT(n - 1)`.
/// - For grades finer than `IT3` (`IT01`, `IT0`, `IT1`, `IT2`), `Δ = 0`.
double deltaValueForStepMicrons(NominalSizeStep primaryStep, ItGrade grade) {
  if (primaryStep.index == 0) {
    return 0.0;
  }
  if (grade.gradeNumber < 3 || grade.gradeNumber > 8) {
    return 0.0;
  }
  final current = _iso286ItTableMicrons[primaryStep.index][grade.index];
  final previous = _iso286ItTableMicrons[primaryStep.index][grade.index - 1];
  return current - previous;
}
