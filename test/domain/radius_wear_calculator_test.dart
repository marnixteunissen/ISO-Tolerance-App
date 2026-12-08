import 'package:flutter_test/flutter_test.dart';
import 'package:iso_tolerance_app/domain/wear/wear.dart';

void main() {
  group('RadiusWearCalculator — CNC G41/G42 Sign Conventions', () {
    test('Hole (Internal) undersize -> negative radius wear (cut more) & Reworkable', () {
      // Ø25 H7: 25.000 – 25.021 mm, Aim 50% = 25.0105 mm
      // Probed 24.9965 mm (undersize by 0.014 mm from target, below minLimit)
      final outcome = RadiusWearCalculator.calculate(
        featureType: FeatureType.hole,
        minLimitMm: 25.000,
        maxLimitMm: 25.021,
        measuredDiameterMm: 24.9965,
        aimPercent: 50.0,
      );

      final result = outcome.valueOrNull!;
      expect(result.targetDiameterMm, closeTo(25.0105, 1e-6));
      expect(result.radiusWearDeltaMm, closeTo(-0.0070, 1e-6));
      expect(result.diameterWearDeltaMm, closeTo(-0.0140, 1e-6));
      expect(result.direction, WearDirection.cutMore);
      expect(result.status, MeasurementStatus.reworkable);
    });

    test('Hole (Internal) in-tolerance but below aim -> negative wear & In Tolerance', () {
      // Ø25 H7: 25.000 – 25.021 mm, Aim 50% = 25.0105 mm, Probed 25.002 mm
      final result = RadiusWearCalculator.calculate(
        featureType: FeatureType.hole,
        minLimitMm: 25.000,
        maxLimitMm: 25.021,
        measuredDiameterMm: 25.002,
        aimPercent: 50.0,
      ).valueOrNull!;

      expect(result.radiusWearDeltaMm, closeTo(-0.00425, 1e-6));
      expect(result.diameterWearDeltaMm, closeTo(-0.0085, 1e-6));
      expect(result.direction, WearDirection.cutMore);
      expect(result.status, MeasurementStatus.inTolerance);
    });

    test('Hole (Internal) oversize -> positive radius wear (cut less) & Out of Spec', () {
      final result = RadiusWearCalculator.calculate(
        featureType: FeatureType.hole,
        minLimitMm: 25.000,
        maxLimitMm: 25.021,
        measuredDiameterMm: 25.025,
        aimPercent: 50.0,
      ).valueOrNull!;

      expect(result.radiusWearDeltaMm, closeTo(0.00725, 1e-6));
      expect(result.diameterWearDeltaMm, closeTo(0.0145, 1e-6));
      expect(result.direction, WearDirection.cutLess);
      expect(result.status, MeasurementStatus.outOfSpec);
    });

    test('Boss (External) oversize -> negative radius wear (cut more) & Reworkable', () {
      // Ø25 g6: 24.980 – 24.993 mm, Aim 50% = 24.9865 mm, Probed 24.9965 mm
      final result = RadiusWearCalculator.calculate(
        featureType: FeatureType.boss,
        minLimitMm: 24.980,
        maxLimitMm: 24.993,
        measuredDiameterMm: 24.9965,
        aimPercent: 50.0,
      ).valueOrNull!;

      expect(result.targetDiameterMm, closeTo(24.9865, 1e-6));
      expect(result.radiusWearDeltaMm, closeTo(-0.0050, 1e-6));
      expect(result.diameterWearDeltaMm, closeTo(-0.0100, 1e-6));
      expect(result.direction, WearDirection.cutMore);
      expect(result.status, MeasurementStatus.reworkable);
    });

    test('Boss (External) undersize -> positive radius wear (cut less) & Out of Spec', () {
      final result = RadiusWearCalculator.calculate(
        featureType: FeatureType.boss,
        minLimitMm: 24.980,
        maxLimitMm: 24.993,
        measuredDiameterMm: 24.9765,
        aimPercent: 50.0,
      ).valueOrNull!;

      expect(result.radiusWearDeltaMm, closeTo(0.0050, 1e-6));
      expect(result.direction, WearDirection.cutLess);
      expect(result.status, MeasurementStatus.outOfSpec);
    });
  });

  group('RadiusWearCalculator — Aim Band, Current Wear & Validation', () {
    test(
      'respects custom aim percentages (0%, 25%, 75%, 100%) and current wear',
      () {
        // 25.000 – 25.020 mm (width 0.020 mm)
        // Aim 75% -> target = 25.015 mm
        // Probed 25.005 mm -> ΔD = -0.010 -> ΔR = -0.005 mm
        // Current R wear = -0.012 mm -> New R wear = -0.017 mm
        final result = RadiusWearCalculator.calculate(
          featureType: FeatureType.hole,
          minLimitMm: 25.000,
          maxLimitMm: 25.020,
          measuredDiameterMm: 25.005,
          aimPercent: 75.0,
          currentRadiusWearMm: -0.012,
        ).valueOrNull!;

        expect(result.targetDiameterMm, closeTo(25.015, 1e-6));
        expect(result.radiusWearDeltaMm, closeTo(-0.005, 1e-6));
        expect(result.newRadiusWearMm, closeTo(-0.017, 1e-6));
        expect(result.measuredBandPercent, closeTo(25.0, 1e-6));
      },
    );

    test('exact match produces zero wear and onTarget direction', () {
      final result = RadiusWearCalculator.calculate(
        featureType: FeatureType.hole,
        minLimitMm: 25.000,
        maxLimitMm: 25.020,
        measuredDiameterMm: 25.010,
        aimPercent: 50.0,
      ).valueOrNull!;

      expect(result.radiusWearDeltaMm, 0.0);
      expect(result.diameterWearDeltaMm, 0.0);
      expect(result.direction, WearDirection.onTarget);
      expect(result.status, MeasurementStatus.inTolerance);
    });

    test(
      'rejects invalid limits, non-positive diameter, or out-of-range aim%',
      () {
        expect(
          RadiusWearCalculator.calculate(
            featureType: FeatureType.hole,
            minLimitMm: 25.020,
            maxLimitMm: 25.000,
            measuredDiameterMm: 25.010,
          ).isSuccess,
          isFalse,
        );
        expect(
          RadiusWearCalculator.calculate(
            featureType: FeatureType.hole,
            minLimitMm: 25.000,
            maxLimitMm: 25.020,
            measuredDiameterMm: 0,
          ).isSuccess,
          isFalse,
        );
        expect(
          RadiusWearCalculator.calculate(
            featureType: FeatureType.hole,
            minLimitMm: 25.000,
            maxLimitMm: 25.020,
            measuredDiameterMm: 25.010,
            aimPercent: 120,
          ).isSuccess,
          isFalse,
        );
      },
    );

    test('formatSummary outputs concise shop-floor copy string', () {
      final result = RadiusWearCalculator.calculate(
        featureType: FeatureType.hole,
        minLimitMm: 25.000,
        maxLimitMm: 25.021,
        measuredDiameterMm: 25.002,
        aimPercent: 50.0,
        currentRadiusWearMm: -0.010,
      ).valueOrNull!;

      final summary = RadiusWearCalculator.formatSummary(
        result,
        toleranceLabel: 'Ø25 H7',
      );
      expect(summary, contains('Ø25 H7 (Hole)'));
      expect(summary, contains('ΔR Wear: -0.0043 mm'));
      expect(summary, contains('New R Wear: -0.0143 mm'));
      expect(summary, contains('Status: In Tolerance'));
    });
  });

  group('RadiusWearCalculator — Programmed Nominal & Pre-Finish Stock', () {
    test(
      'Hole pre-finish with radial stock computes predicted finish & ΔR',
      () {
        // Ø25 H7 (25.000–25.021), Aim 50% = 25.0105
        // Programmed Nominal = 25.000, Radial Stock = 0.050 (0.100 on Ø)
        // Expected Pre-Finish Ø = 24.9000, Probed = 24.8940 (tool error -0.006)
        // Predicted Finish Ø (at 0 stock, unchanged wear) = 24.9940
        // Required ΔR = (24.9940 - 25.0105) / 2 = -0.00825 mm
        final result = RadiusWearCalculator.calculate(
          featureType: FeatureType.hole,
          minLimitMm: 25.000,
          maxLimitMm: 25.021,
          measuredDiameterMm: 24.8940,
          aimPercent: 50.0,
          programmedNominalMm: 25.000,
          programmedRadialStockMm: 0.050,
        ).valueOrNull!;

        expect(result.hasPreFinishStock, isTrue);
        expect(result.expectedProbedDiameterMm, closeTo(24.9000, 1e-6));
        expect(result.toolErrorVsProgramMm, closeTo(-0.0060, 1e-6));
        expect(result.predictedFinishDiameterMm, closeTo(24.9940, 1e-6));
        expect(result.radiusWearDeltaMm, closeTo(-0.00825, 1e-6));
        expect(result.direction, WearDirection.cutMore);
        expect(result.status, MeasurementStatus.reworkable);
      },
    );

    test(
      'Boss pre-finish with radial stock computes predicted finish & ΔR',
      () {
        // Ø25 g6 (24.980–24.993), Aim 50% = 24.9865
        // Programmed Nominal = 25.000, Radial Stock = 0.050 (0.100 on Ø)
        // Expected Pre-Finish Ø = 25.1000, Probed = 25.1040 (tool error +0.004)
        // Predicted Finish Ø = 25.0040
        // Required ΔR = (24.9865 - 25.0040) / 2 = -0.00875 mm (cut more to shrink boss)
        final result = RadiusWearCalculator.calculate(
          featureType: FeatureType.boss,
          minLimitMm: 24.980,
          maxLimitMm: 24.993,
          measuredDiameterMm: 25.1040,
          aimPercent: 50.0,
          programmedNominalMm: 25.000,
          programmedRadialStockMm: 0.050,
        ).valueOrNull!;

        expect(result.expectedProbedDiameterMm, closeTo(25.1000, 1e-6));
        expect(result.toolErrorVsProgramMm, closeTo(0.0040, 1e-6));
        expect(result.predictedFinishDiameterMm, closeTo(25.0040, 1e-6));
        expect(result.radiusWearDeltaMm, closeTo(-0.00875, 1e-6));
        expect(result.direction, WearDirection.cutMore);
        expect(result.status, MeasurementStatus.reworkable);
      },
    );

    test(
      'rejects negative programmed stock or non-positive programmed nominal',
      () {
        expect(
          RadiusWearCalculator.calculate(
            featureType: FeatureType.hole,
            minLimitMm: 25.000,
            maxLimitMm: 25.021,
            measuredDiameterMm: 24.950,
            programmedRadialStockMm: -0.01,
          ).isSuccess,
          isFalse,
        );
        expect(
          RadiusWearCalculator.calculate(
            featureType: FeatureType.hole,
            minLimitMm: 25.000,
            maxLimitMm: 25.021,
            measuredDiameterMm: 24.950,
            programmedNominalMm: 0,
          ).isSuccess,
          isFalse,
        );
      },
    );
  });
}
