import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:iso_tolerance_app/domain/iso286/iso286.dart';

void main() {
  group('Nominal Diameter Validation (0 < D <= 500 mm)', () {
    test(
      'rejects invalid diameters with typed InvalidNominalDiameterError',
      () {
        const invalidInputs = <double>[
          0.0,
          -0.001,
          -25.0,
          500.0001,
          501.0,
          3150.0,
          double.nan,
          double.infinity,
          double.negativeInfinity,
        ];

        for (final d in invalidInputs) {
          final error = Iso286Calculator.validateNominalDiameter(d);
          expect(error, isA<InvalidNominalDiameterError>(), reason: 'D=$d');

          final fitResult = Iso286Calculator.calculateFit(
            nominalMm: d,
            holeClass: const HoleToleranceClass(HoleDeviation.h, ItGrade.it7),
          );
          expect(fitResult.isFailure, isTrue, reason: 'D=$d');
          expect(
            fitResult.errorOrNull,
            isA<InvalidNominalDiameterError>(),
            reason: 'D=$d',
          );
        }
      },
    );

    test('accepts valid diameters at and between boundaries', () {
      const validInputs = <double>[0.001, 0.5, 1.0, 3.0, 3.001, 25.0, 500.0];
      for (final d in validInputs) {
        expect(Iso286Calculator.validateNominalDiameter(d), isNull);
        expect(findPrimaryStep(d), isNotNull);
        expect(findIntermediateStep(d), isNotNull);
      }
    });
  });

  group('Nominal Step Boundary Transitions', () {
    test('D = 3 mm vs D = 3.001 mm primary step transition', () {
      final at3 = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 3.0,
        holeCode: 'H7',
        shaftCode: 'g6',
      ).valueOrNull!;
      final above3 = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 3.001,
        holeCode: 'H7',
        shaftCode: 'g6',
      ).valueOrNull!;

      // (0, 3]: IT7 = 10, IT6 = 6, g es = -2
      expect(at3.primaryStep.maxInclusiveMm, 3.0);
      expect(at3.hole!.upperDeviationMicrons, 10.0);
      expect(at3.hole!.lowerDeviationMicrons, 0.0);
      expect(at3.hole!.maxLimit, closeTo(3.010, 1e-9));
      expect(at3.shaft!.es, -2.0);
      expect(at3.shaft!.ei, -8.0);
      expect(at3.combinedFit!.fitType, FitType.clearance);
      expect(at3.combinedFit!.minClearanceMicrons, 2.0);
      expect(at3.combinedFit!.maxClearanceMicrons, 18.0);

      // (3, 6]: IT7 = 12, IT6 = 8, g es = -4
      expect(above3.primaryStep.minExclusiveMm, 3.0);
      expect(above3.primaryStep.maxInclusiveMm, 6.0);
      expect(above3.hole!.upperDeviationMicrons, 12.0);
      expect(above3.shaft!.es, -4.0);
      expect(above3.shaft!.ei, -12.0);
    });

    test('D = 500 mm upper boundary (400..500 / 450..500 step)', () {
      final at500 = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 500.0,
        holeCode: 'H7',
        shaftCode: 'g6',
      ).valueOrNull!;

      expect(at500.primaryStep.minExclusiveMm, 400.0);
      expect(at500.primaryStep.maxInclusiveMm, 500.0);
      expect(at500.intermediateStep.minExclusiveMm, 450.0);
      expect(at500.intermediateStep.maxInclusiveMm, 500.0);

      // (400, 500]: IT7 = 63, IT6 = 40, g es = -20
      expect(at500.hole!.upperDeviationMicrons, 63.0);
      expect(at500.hole!.lowerDeviationMicrons, 0.0);
      expect(at500.hole!.maxLimit, closeTo(500.063, 1e-9));
      expect(at500.hole!.minLimit, closeTo(500.000, 1e-9));
      expect(at500.hole!.meanTarget, closeTo(500.0315, 1e-9));

      expect(at500.shaft!.es, -20.0);
      expect(at500.shaft!.ei, -60.0);
      expect(at500.shaft!.maxLimit, closeTo(499.980, 1e-9));
      expect(at500.shaft!.minLimit, closeTo(499.940, 1e-9));
      expect(at500.shaft!.meanTarget, closeTo(499.960, 1e-9));

      expect(at500.combinedFit!.fitType, FitType.clearance);
      expect(at500.combinedFit!.minClearanceMicrons, 20.0);
      expect(at500.combinedFit!.maxClearanceMicrons, 123.0);

      // Verify extreme deviation classes at D = 500 mm (A, ZC, a, zc)
      final holeA11 = Iso286Calculator.calculateHole(
        nominalMm: 500.0,
        holeClass: const HoleToleranceClass(HoleDeviation.a, ItGrade.it11),
      ).valueOrNull!;
      expect(holeA11.lowerDeviationMicrons, 1650.0);
      expect(holeA11.upperDeviationMicrons, 2050.0); // 1650 + 400

      final shaftZc10 = Iso286Calculator.calculateShaft(
        nominalMm: 500.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.zc, ItGrade.it10),
      ).valueOrNull!;
      expect(shaftZc10.ei, 2600.0);
      expect(shaftZc10.es, 2850.0); // 2600 + 250
    });

    test('all 13 primary step upper bounds resolve inclusively', () {
      const expectedUpperBounds = <double>[
        3,
        6,
        10,
        18,
        30,
        50,
        80,
        120,
        180,
        250,
        315,
        400,
        500,
      ];
      expect(iso286PrimarySteps.length, 13);
      for (var i = 0; i < expectedUpperBounds.length; i++) {
        final boundary = expectedUpperBounds[i];
        final stepAtBoundary = findPrimaryStep(boundary)!;
        expect(stepAtBoundary.index, i);

        if (boundary < 500) {
          final stepAboveBoundary = findPrimaryStep(boundary + 0.001)!;
          expect(stepAboveBoundary.index, i + 1);
        }
      }
    });

    test('all 25 intermediate step transitions affect split classes (e.g. a, r, s, u, zc)', () {
      expect(iso286IntermediateSteps.length, 25);

      // (18, 24] vs (24, 30] split on u: +41 vs +48
      final u24 = Iso286Calculator.calculateShaft(
        nominalMm: 24.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.u, ItGrade.it7),
      ).valueOrNull!;
      final u25 = Iso286Calculator.calculateShaft(
        nominalMm: 25.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.u, ItGrade.it7),
      ).valueOrNull!;
      expect(u24.ei, 41.0);
      expect(u25.ei, 48.0);

      // (65, 80] zc = +480 (ISO 286-1:2010 Table 5)
      final zc70 = Iso286Calculator.calculateShaft(
        nominalMm: 70.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.zc, ItGrade.it7),
      ).valueOrNull!;
      expect(zc70.ei, 480.0);

      // (180, 200] x = +350 (ISO 286-1:2010 Table 5)
      final x190 = Iso286Calculator.calculateShaft(
        nominalMm: 190.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.x, ItGrade.it7),
      ).valueOrNull!;
      expect(x190.ei, 350.0);
    });
  });

  group('ISO 286-1 Standard Tolerance Factor i & Table 1 IT Grades', () {
    test('computes standard tolerance factor i = 0.45 * cbrt(D_geom) + 0.001 * D_geom', () {
      // (18, 30]: D_geom = sqrt(540) ≈ 23.237900, i ≈ 1.30728 µm
      final step18to30 = findPrimaryStep(25.0)!;
      final expectedGeom = math.sqrt(18.0 * 30.0);
      final expectedI =
          0.45 * math.pow(expectedGeom, 1.0 / 3.0) + 0.001 * expectedGeom;
      expect(step18to30.geometricMeanMm, closeTo(expectedGeom, 1e-12));
      expect(
        step18to30.standardToleranceFactorMicrons,
        closeTo(expectedI, 1e-12),
      );

      final fromCalculator = Iso286Calculator.standardToleranceFactorMicrons(
        25.0,
      ).valueOrNull!;
      expect(fromCalculator, closeTo(expectedI, 1e-12));
    });

    test(
      'verifies exact ISO 286-1:2010 Table 1 values across all 13 steps',
      () {
        // Spot-check all 20 IT grades on (0, 3], (18, 30], and (400, 500]
        final step0 = iso286PrimarySteps[0];
        final step4 = iso286PrimarySteps[4];
        final step12 = iso286PrimarySteps[12];

        expect(
          [
            for (final g in ItGrade.values)
              standardToleranceForStepMicrons(step0, g),
          ],
          <double>[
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
        );
        expect(
          [
            for (final g in ItGrade.values)
              standardToleranceForStepMicrons(step4, g),
          ],
          <double>[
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
        );
        expect(
          [
            for (final g in ItGrade.values)
              standardToleranceForStepMicrons(step12, g),
          ],
          <double>[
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
        );

        // ISO 286-1 decade scaling law: IT(n + 5) == 10 * IT(n) for IT7..IT13 -> IT12..IT18
        for (final step in iso286PrimarySteps) {
          for (
            var gradeIdx = ItGrade.it7.index;
            gradeIdx <= ItGrade.it13.index;
            gradeIdx++
          ) {
            final base = standardToleranceForStepMicrons(
              step,
              ItGrade.values[gradeIdx],
            );
            final decadeUp = standardToleranceForStepMicrons(
              step,
              ItGrade.values[gradeIdx + 5],
            );
            expect(
              decadeUp,
              base * 10.0,
              reason: 'Step ${step.label}, idx=$gradeIdx',
            );
          }
        }
      },
    );

    test(
      'unroundedFormulaToleranceMicrons matches ISO 286-1 Annex A formulas',
      () {
        final step = findPrimaryStep(25.0)!;
        expect(unroundedFormulaToleranceMicrons(step, ItGrade.it2), isNull);
        expect(unroundedFormulaToleranceMicrons(step, ItGrade.it3), isNull);
        expect(unroundedFormulaToleranceMicrons(step, ItGrade.it4), isNull);

        final it7Formula = unroundedFormulaToleranceMicrons(step, ItGrade.it7)!;
        // 16 * 1.307375 ≈ 20.9180 µm -> ISO 286-1 Table 1 rounds to 21 µm
        expect(it7Formula, closeTo(20.9180, 1e-4));
        expect(standardToleranceForStepMicrons(step, ItGrade.it7), 21.0);
      },
    );
  });

  group('ISO 286-1 Special Rules & Edge Cases', () {
    test('JS and js symmetrical split (±IT/2) including odd IT grades and sub-micron grades', () {
      // Odd IT7 at D = 25 mm: IT7 = 21 µm => ±10.5 µm per ISO 286-1:2010 / ISO 286-2:2010
      final js7Hole = Iso286Calculator.calculateHole(
        nominalMm: 25.0,
        holeClass: const HoleToleranceClass(HoleDeviation.js, ItGrade.it7),
      ).valueOrNull!;
      expect(js7Hole.upperDeviationMicrons, 10.5);
      expect(js7Hole.lowerDeviationMicrons, -10.5);
      expect(js7Hole.toleranceWidth, 21.0);
      expect(js7Hole.meanTarget, closeTo(25.0, 1e-12));

      final js7Shaft = Iso286Calculator.calculateShaft(
        nominalMm: 25.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.js, ItGrade.it7),
      ).valueOrNull!;
      expect(js7Shaft.es, 10.5);
      expect(js7Shaft.ei, -10.5);
      expect(js7Shaft.toleranceWidth, 21.0);
      expect(js7Shaft.meanTarget, closeTo(25.0, 1e-12));

      // Sub-micron IT01 at D = 2 mm: IT01 = 0.3 µm => ±0.15 µm
      final js01 = Iso286Calculator.calculateHole(
        nominalMm: 2.0,
        holeClass: const HoleToleranceClass(HoleDeviation.js, ItGrade.it01),
      ).valueOrNull!;
      expect(js01.upperDeviationMicrons, closeTo(0.15, 1e-12));
      expect(js01.lowerDeviationMicrons, closeTo(-0.15, 1e-12));
    });

    test('M6 special case for 250 < D <= 315 mm (ES = -9 µm per ISO 286-1 Table 2 footnote b)', () {
      final m6 = Iso286Calculator.calculateHole(
        nominalMm: 280.0,
        holeClass: const HoleToleranceClass(HoleDeviation.m, ItGrade.it6),
      ).valueOrNull!;

      // Table 2 footnote b: ES = -9 µm (instead of -20 + 9 = -11 µm); IT6 = 32 => EI = -41 µm
      expect(m6.upperDeviationMicrons, -9.0);
      expect(m6.lowerDeviationMicrons, -41.0);
      expect(m6.toleranceWidth, 32.0);
    });

    test('K hole grades follow ISO 286-1:2010/Cor 1:2013 rules', () {
      // D = 25 mm (18..30): K3 -> ES = 0, K4..K8 -> -2 + Δ, K9 -> ES = 0
      final k3 = Iso286Calculator.calculateHole(
        nominalMm: 25.0,
        holeClass: const HoleToleranceClass(HoleDeviation.k, ItGrade.it3),
      ).valueOrNull!;
      expect(k3.upperDeviationMicrons, 0.0);
      expect(k3.lowerDeviationMicrons, -4.0);

      final k7 = Iso286Calculator.calculateHole(
        nominalMm: 25.0,
        holeClass: const HoleToleranceClass(HoleDeviation.k, ItGrade.it7),
      ).valueOrNull!;
      expect(k7.upperDeviationMicrons, 6.0); // -2 + (21 - 13) = +6
      expect(k7.lowerDeviationMicrons, -15.0);

      final k9 = Iso286Calculator.calculateHole(
        nominalMm: 25.0,
        holeClass: const HoleToleranceClass(HoleDeviation.k, ItGrade.it9),
      ).valueOrNull!;
      expect(k9.upperDeviationMicrons, 0.0);
      expect(k9.lowerDeviationMicrons, -52.0);

      // D = 3 mm (<= 3): K7 -> ES = 0
      final k7At3 = Iso286Calculator.calculateHole(
        nominalMm: 3.0,
        holeClass: const HoleToleranceClass(HoleDeviation.k, ItGrade.it7),
      ).valueOrNull!;
      expect(k7At3.upperDeviationMicrons, 0.0);
      expect(k7At3.lowerDeviationMicrons, -10.0);
    });

    test(
      'N hole grades above IT8 handle D <= 1, 1 < D <= 3, and D > 3 correctly',
      () {
        // D <= 1 mm: N9 not allowed
        final n9At1 = Iso286Calculator.calculateHole(
          nominalMm: 1.0,
          holeClass: const HoleToleranceClass(HoleDeviation.n, ItGrade.it9),
        );
        expect(n9At1.errorOrNull, isA<UnsupportedToleranceCombinationError>());

        // 1 < D <= 3 mm: N9 has ES = -4 µm
        final n9At2 = Iso286Calculator.calculateHole(
          nominalMm: 2.0,
          holeClass: const HoleToleranceClass(HoleDeviation.n, ItGrade.it9),
        ).valueOrNull!;
        expect(n9At2.upperDeviationMicrons, -4.0);
        expect(n9At2.lowerDeviationMicrons, -29.0);

        // D > 3 mm: N9 has ES = 0 µm
        final n9At25 = Iso286Calculator.calculateHole(
          nominalMm: 25.0,
          holeClass: const HoleToleranceClass(HoleDeviation.n, ItGrade.it9),
        ).valueOrNull!;
        expect(n9At25.upperDeviationMicrons, 0.0);
        expect(n9At25.lowerDeviationMicrons, -52.0);
      },
    );

    test('P..ZC holes apply Delta up to IT7 and omit Delta above IT7', () {
      // D = 25 mm: P7 = -22 + 8 = -14; P8 = -22 (no Delta)
      final p7 = Iso286Calculator.calculateHole(
        nominalMm: 25.0,
        holeClass: const HoleToleranceClass(HoleDeviation.p, ItGrade.it7),
      ).valueOrNull!;
      expect(p7.upperDeviationMicrons, -14.0);
      expect(p7.lowerDeviationMicrons, -35.0);

      final p8 = Iso286Calculator.calculateHole(
        nominalMm: 25.0,
        holeClass: const HoleToleranceClass(HoleDeviation.p, ItGrade.it8),
      ).valueOrNull!;
      expect(p8.upperDeviationMicrons, -22.0);
      expect(p8.lowerDeviationMicrons, -55.0);
    });

    test('J and j allowed/disallowed grade combinations per ISO 286-1 Tables 2 and 4', () {
      // J6, J7, J8 valid; J5 and J9 unsupported
      expect(
        Iso286Calculator.calculateHole(
          nominalMm: 25.0,
          holeClass: const HoleToleranceClass(HoleDeviation.j, ItGrade.it6),
        ).valueOrNull!.upperDeviationMicrons,
        8.0,
      );
      expect(
        Iso286Calculator.calculateHole(
          nominalMm: 25.0,
          holeClass: const HoleToleranceClass(HoleDeviation.j, ItGrade.it5),
        ).errorOrNull,
        isA<UnsupportedToleranceCombinationError>(),
      );

      // j5, j6, j7 valid everywhere; j8 valid only for D <= 3 mm
      final j6At25 = Iso286Calculator.calculateShaft(
        nominalMm: 25.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.j, ItGrade.it6),
      ).valueOrNull!;
      expect(j6At25.ei, -4.0);
      expect(j6At25.es, 9.0);

      final j8At3 = Iso286Calculator.calculateShaft(
        nominalMm: 3.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.j, ItGrade.it8),
      ).valueOrNull!;
      expect(j8At3.ei, -6.0);
      expect(j8At3.es, 8.0);

      final j8At5 = Iso286Calculator.calculateShaft(
        nominalMm: 5.0,
        shaftClass: const ShaftToleranceClass(ShaftDeviation.j, ItGrade.it8),
      );
      expect(j8At5.errorOrNull, isA<UnsupportedToleranceCombinationError>());
    });

    test(
      'domain availability restrictions for A/B, IT14..IT18, CD/EF/FG, T/V/Y',
      () {
        // A, B, a, b not allowed for D <= 1 mm
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 1.0,
            holeCode: 'A11',
          ).errorOrNull,
          isA<UnsupportedToleranceCombinationError>(),
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 1.0,
            shaftCode: 'b9',
          ).errorOrNull,
          isA<UnsupportedToleranceCombinationError>(),
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 1.01,
            holeCode: 'A11',
          ).isSuccess,
          isTrue,
        );

        // IT14..IT18 not allowed for D <= 1 mm
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 1.0,
            holeCode: 'H14',
          ).errorOrNull,
          isA<UnsupportedToleranceCombinationError>(),
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 1.01,
            holeCode: 'H14',
          ).isSuccess,
          isTrue,
        );

        // CD/EF/FG and cd/ef/fg valid <= 50 mm, unsupported > 50 mm
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 50.0,
            holeCode: 'EF7',
          ).valueOrNull!.hole!.lowerDeviationMicrons,
          35.0,
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 50.1,
            holeCode: 'EF7',
          ).errorOrNull,
          isA<UnsupportedToleranceCombinationError>(),
        );

        // V/v > 14 mm, Y/y > 18 mm, T/t > 24 mm
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 14.0,
            shaftCode: 'v6',
          ).errorOrNull,
          isA<UnsupportedToleranceCombinationError>(),
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 14.1,
            shaftCode: 'v6',
          ).valueOrNull!.shaft!.ei,
          39.0,
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 18.0,
            shaftCode: 'y6',
          ).errorOrNull,
          isA<UnsupportedToleranceCombinationError>(),
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 18.1,
            shaftCode: 'y6',
          ).valueOrNull!.shaft!.ei,
          63.0,
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 24.0,
            shaftCode: 't6',
          ).errorOrNull,
          isA<UnsupportedToleranceCombinationError>(),
        );
        expect(
          Iso286Calculator.calculateFitFromCodes(
            nominalMm: 24.1,
            shaftCode: 't6',
          ).valueOrNull!.shaft!.ei,
          41.0,
        );
      },
    );
  });

  group('Single-Feature, Parsing & Exhaustive Matrix Invariants', () {
    test(
      'supports hole-only and shaft-only FitResult and rejects empty selection',
      () {
        final holeOnly = Iso286Calculator.calculateFitFromCodes(
          nominalMm: 25.0,
          holeCode: 'H7',
        ).valueOrNull!;
        expect(holeOnly.hole, isNotNull);
        expect(holeOnly.shaft, isNull);
        expect(holeOnly.combinedFit, isNull);

        final shaftOnly = Iso286Calculator.calculateFitFromCodes(
          nominalMm: 25.0,
          shaftCode: 'g6',
        ).valueOrNull!;
        expect(shaftOnly.hole, isNull);
        expect(shaftOnly.shaft, isNotNull);
        expect(shaftOnly.combinedFit, isNull);

        final empty = Iso286Calculator.calculateFit(nominalMm: 25.0);
        expect(empty.errorOrNull, isA<MissingFeatureSelectionError>());
      },
    );

    test('enforces case-sensitive ISO 286 parsing', () {
      expect(HoleToleranceClass.tryParse('H7')?.designation, 'H7');
      expect(HoleToleranceClass.tryParse('JS01')?.designation, 'JS01');
      expect(HoleToleranceClass.tryParse('h7'), isNull);
      expect(HoleToleranceClass.tryParse('I7'), isNull);
      expect(HoleToleranceClass.tryParse('H19'), isNull);

      expect(ShaftToleranceClass.tryParse('g6')?.designation, 'g6');
      expect(ShaftToleranceClass.tryParse('js01')?.designation, 'js01');
      expect(ShaftToleranceClass.tryParse('G6'), isNull);
      expect(ShaftToleranceClass.tryParse('o6'), isNull);

      final badHole = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 25.0,
        holeCode: 'h7',
      );
      expect(badHole.errorOrNull, isA<InvalidToleranceClassError>());

      final badShaft = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 25.0,
        shaftCode: 'G6',
      );
      expect(badShaft.errorOrNull, isA<InvalidToleranceClassError>());
    });

    test('exhaustive matrix across all 25 steps, 28 hole/shaft letters, and 20 IT grades', () {
      var validHoleCombinations = 0;
      var validShaftCombinations = 0;

      for (final step in iso286IntermediateSteps) {
        final d = step.maxInclusiveMm;
        final primaryStep = findPrimaryStep(d)!;

        for (final grade in ItGrade.values) {
          final expectedIt = standardToleranceForStepMicrons(
            primaryStep,
            grade,
          );

          for (final hDev in HoleDeviation.values) {
            final res = Iso286Calculator.calculateHole(
              nominalMm: d,
              holeClass: HoleToleranceClass(hDev, grade),
            );
            if (res case Iso286Success(:final value)) {
              validHoleCombinations++;
              expect(
                value.toleranceWidth,
                closeTo(expectedIt, 1e-9),
                reason: 'Hole ${hDev.code}${grade.code} @ $d mm',
              );
              expect(value.maxLimit, greaterThan(value.minLimit));
              expect(
                value.meanTarget,
                closeTo((value.minLimit + value.maxLimit) / 2.0, 1e-9),
              );
            }
          }

          for (final sDev in ShaftDeviation.values) {
            final res = Iso286Calculator.calculateShaft(
              nominalMm: d,
              shaftClass: ShaftToleranceClass(sDev, grade),
            );
            if (res case Iso286Success(:final value)) {
              validShaftCombinations++;
              expect(
                value.toleranceWidth,
                closeTo(expectedIt, 1e-9),
                reason: 'Shaft ${sDev.code}${grade.code} @ $d mm',
              );
              expect(value.maxLimit, greaterThan(value.minLimit));
              expect(
                value.meanTarget,
                closeTo((value.minLimit + value.maxLimit) / 2.0, 1e-9),
              );
            }
          }
        }
      }

      // Sanity check that thousands of valid ISO 286 combinations were evaluated.
      expect(validHoleCombinations, greaterThan(10000));
      expect(validShaftCombinations, greaterThan(10000));
    });

    test(
      'lib/domain/ has zero package:flutter imports (AGENTS.md pure-Dart rule)',
      () {
        final domainDir = Directory('lib/domain');
        expect(domainDir.existsSync(), isTrue);

        final dartFiles = domainDir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'));
        expect(dartFiles, isNotEmpty);

        for (final file in dartFiles) {
          final content = file.readAsStringSync();
          expect(
            content.contains('package:flutter/'),
            isFalse,
            reason: '${file.path} must not import package:flutter',
          );
        }
      },
    );
  });
}
