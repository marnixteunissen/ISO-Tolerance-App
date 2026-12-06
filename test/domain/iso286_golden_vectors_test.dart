import 'package:flutter_test/flutter_test.dart';
import 'package:iso_tolerance_app/domain/iso286/iso286.dart';

void main() {
  group('SPEC.md Section 3.3 — Golden Test Vectors', () {
    test('Golden Vector 1: Clearance Fit — Ø25 H7/g6', () {
      final result = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 25,
        holeCode: 'H7',
        shaftCode: 'g6',
      );

      expect(result.isSuccess, isTrue);
      final fit = result.valueOrNull!;

      // Hole H7: ES = +21 µm, EI = 0 µm | Limits: 25.000 – 25.021 mm | Mean: 25.0105 mm
      final hole = fit.hole!;
      expect(hole.toleranceClass.designation, 'H7');
      expect(hole.upperDeviationMicrons, 21.0);
      expect(hole.lowerDeviationMicrons, 0.0);
      expect(hole.toleranceWidth, 21.0);
      expect(hole.minLimit, closeTo(25.000, 1e-9));
      expect(hole.maxLimit, closeTo(25.021, 1e-9));
      expect(hole.meanTarget, closeTo(25.0105, 1e-9));

      // Shaft g6: es = -7 µm, ei = -20 µm | Limits: 24.980 – 24.993 mm | Mean: 24.9865 mm
      final shaft = fit.shaft!;
      expect(shaft.toleranceClass.designation, 'g6');
      expect(shaft.es, -7.0);
      expect(shaft.ei, -20.0);
      expect(shaft.toleranceWidth, 13.0);
      expect(shaft.minLimit, closeTo(24.980, 1e-9));
      expect(shaft.maxLimit, closeTo(24.993, 1e-9));
      expect(shaft.meanTarget, closeTo(24.9865, 1e-9));

      // Fit: Clearance | Min clearance: +7 µm, Max clearance: +41 µm
      final combined = fit.combinedFit!;
      expect(combined.fitType, FitType.clearance);
      expect(combined.minClearanceOrMaxInterference, 7.0);
      expect(combined.maxClearanceOrMinInterference, 41.0);
      expect(combined.minClearanceMicrons, 7.0);
      expect(combined.maxClearanceMicrons, 41.0);
      expect(combined.minInterferenceMicrons, isNull);
      expect(combined.maxInterferenceMicrons, isNull);
      expect(combined.fitTolerance, 34.0);
    });

    test('Golden Vector 2: Interference Fit — Ø25 H7/p6', () {
      final result = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 25,
        holeCode: 'H7',
        shaftCode: 'p6',
      );

      expect(result.isSuccess, isTrue);
      final fit = result.valueOrNull!;

      // Hole H7: ES = +21 µm, EI = 0 µm | Limits: 25.000 – 25.021 mm
      final hole = fit.hole!;
      expect(hole.upperDeviationMicrons, 21.0);
      expect(hole.lowerDeviationMicrons, 0.0);
      expect(hole.minLimit, closeTo(25.000, 1e-9));
      expect(hole.maxLimit, closeTo(25.021, 1e-9));
      expect(hole.meanTarget, closeTo(25.0105, 1e-9));

      // Shaft p6: es = +35 µm, ei = +22 µm | Limits: 25.022 – 25.035 mm
      final shaft = fit.shaft!;
      expect(shaft.es, 35.0);
      expect(shaft.ei, 22.0);
      expect(shaft.toleranceWidth, 13.0);
      expect(shaft.minLimit, closeTo(25.022, 1e-9));
      expect(shaft.maxLimit, closeTo(25.035, 1e-9));
      expect(shaft.meanTarget, closeTo(25.0285, 1e-9));

      // Fit: Interference | Min interference: 1 µm, Max interference: 35 µm
      final combined = fit.combinedFit!;
      expect(combined.fitType, FitType.interference);
      expect(combined.minClearanceOrMaxInterference, -35.0);
      expect(combined.maxClearanceOrMinInterference, -1.0);
      expect(combined.minInterferenceMicrons, 1.0);
      expect(combined.maxInterferenceMicrons, 35.0);
      expect(combined.minClearanceMicrons, isNull);
      expect(combined.maxClearanceMicrons, isNull);
      expect(combined.fitTolerance, 34.0);
    });

    test('Golden Vector 3: Transition Fit — Ø40 H7/k6', () {
      final result = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 40,
        holeCode: 'H7',
        shaftCode: 'k6',
      );

      expect(result.isSuccess, isTrue);
      final fit = result.valueOrNull!;

      // Hole H7: ES = +25 µm, EI = 0 µm | Limits: 40.000 – 40.025 mm
      final hole = fit.hole!;
      expect(hole.upperDeviationMicrons, 25.0);
      expect(hole.lowerDeviationMicrons, 0.0);
      expect(hole.toleranceWidth, 25.0);
      expect(hole.minLimit, closeTo(40.000, 1e-9));
      expect(hole.maxLimit, closeTo(40.025, 1e-9));
      expect(hole.meanTarget, closeTo(40.0125, 1e-9));

      // Shaft k6: es = +18 µm, ei = +2 µm | Limits: 40.002 – 40.018 mm
      final shaft = fit.shaft!;
      expect(shaft.es, 18.0);
      expect(shaft.ei, 2.0);
      expect(shaft.toleranceWidth, 16.0);
      expect(shaft.minLimit, closeTo(40.002, 1e-9));
      expect(shaft.maxLimit, closeTo(40.018, 1e-9));
      expect(shaft.meanTarget, closeTo(40.010, 1e-9));

      // Fit: Transition | Max clearance: +23 µm, Max interference: 18 µm
      final combined = fit.combinedFit!;
      expect(combined.fitType, FitType.transition);
      expect(combined.minClearanceOrMaxInterference, -18.0);
      expect(combined.maxClearanceOrMinInterference, 23.0);
      expect(combined.maxClearanceMicrons, 23.0);
      expect(combined.maxInterferenceMicrons, 18.0);
      expect(combined.minClearanceMicrons, isNull);
      expect(combined.minInterferenceMicrons, isNull);
      expect(combined.fitTolerance, 41.0);
    });
  });

  group('Additional ISO 286-2:2010 Verified Reference Fits', () {
    test('Zero minimum clearance boundary: Ø25 H7/h6 is clearance', () {
      final fit = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 25,
        holeCode: 'H7',
        shaftCode: 'h6',
      ).valueOrNull!;

      expect(fit.combinedFit!.fitType, FitType.clearance);
      expect(fit.combinedFit!.minClearanceOrMaxInterference, 0.0);
      expect(fit.combinedFit!.maxClearanceOrMinInterference, 34.0);
    });

    test(
      'Zero minimum interference boundary: Ø3 H6/p5 (ES == ei == +6 µm)',
      () {
        // Ø25 H7/p6 has min interference = 1 µm; test exact ES == ei case:
        // At D = 3 mm: H6 (+6/0) and p5 (ei = +6, es = +10) => ES == ei == +6 => interference (min 0, max 10).
        final fit = Iso286Calculator.calculateFitFromCodes(
          nominalMm: 3,
          holeCode: 'H6',
          shaftCode: 'p5',
        ).valueOrNull!;

        expect(fit.hole!.upperDeviationMicrons, 6.0);
        expect(fit.shaft!.ei, 6.0);
        expect(fit.combinedFit!.fitType, FitType.interference);
        expect(fit.combinedFit!.maxClearanceOrMinInterference, 0.0);
        expect(fit.combinedFit!.minInterferenceMicrons, 0.0);
        expect(fit.combinedFit!.maxInterferenceMicrons, 10.0);
      },
    );

    test('ISO 286-1 Annex B Example: Ø36 H8/f7', () {
      final fit = Iso286Calculator.calculateFitFromCodes(
        nominalMm: 36,
        holeCode: 'H8',
        shaftCode: 'f7',
      ).valueOrNull!;

      expect(fit.hole!.upperDeviationMicrons, 39.0);
      expect(fit.hole!.lowerDeviationMicrons, 0.0);
      expect(fit.hole!.maxLimit, closeTo(36.039, 1e-9));
      expect(fit.hole!.minLimit, closeTo(36.000, 1e-9));

      expect(fit.shaft!.es, -25.0);
      expect(fit.shaft!.ei, -50.0);
      expect(fit.shaft!.maxLimit, closeTo(35.975, 1e-9));
      expect(fit.shaft!.minLimit, closeTo(35.950, 1e-9));

      expect(fit.combinedFit!.fitType, FitType.clearance);
      expect(fit.combinedFit!.minClearanceMicrons, 25.0);
      expect(fit.combinedFit!.maxClearanceMicrons, 89.0);
    });

    test('Hole-basis vs Shaft-basis Delta equivalence: H7/k6 == K7/h6, H7/p6 == P7/h6', () {
      for (final diameter in [
        5.0,
        15.0,
        25.0,
        40.0,
        75.0,
        150.0,
        300.0,
        500.0,
      ]) {
        for (final pair in [
          ('k', 'K'),
          ('m', 'M'),
          ('n', 'N'),
          ('p', 'P'),
          ('r', 'R'),
          ('s', 'S'),
          ('u', 'U'),
          ('x', 'X'),
          ('z', 'Z'),
        ]) {
          final holeBasis = Iso286Calculator.calculateFitFromCodes(
            nominalMm: diameter,
            holeCode: 'H7',
            shaftCode: '${pair.$1}6',
          ).valueOrNull!;

          final shaftBasis = Iso286Calculator.calculateFitFromCodes(
            nominalMm: diameter,
            holeCode: '${pair.$2}7',
            shaftCode: 'h6',
          ).valueOrNull!;

          expect(
            shaftBasis.combinedFit!.fitType,
            holeBasis.combinedFit!.fitType,
            reason:
                'Fit type mismatch at D=$diameter for ${pair.$2}7/h6 vs H7/${pair.$1}6',
          );
          expect(
            shaftBasis.combinedFit!.minClearanceOrMaxInterference,
            holeBasis.combinedFit!.minClearanceOrMaxInterference,
            reason:
                'EI-es mismatch at D=$diameter for ${pair.$2}7/h6 vs H7/${pair.$1}6',
          );
          expect(
            shaftBasis.combinedFit!.maxClearanceOrMinInterference,
            holeBasis.combinedFit!.maxClearanceOrMinInterference,
            reason:
                'ES-ei mismatch at D=$diameter for ${pair.$2}7/h6 vs H7/${pair.$1}6',
          );
        }
      }
    });
  });
}
