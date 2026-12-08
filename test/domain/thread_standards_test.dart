import 'package:flutter_test/flutter_test.dart';
import 'package:iso_tolerance_app/domain/threads/threads.dart';

void main() {
  group('ThreadCatalog — Verified Standard Values', () {
    test('ISO Metric Coarse golden values (M6, M8, M10, M12)', () {
      final m6 = ThreadCatalog.findByDesignation('M6')!;
      expect(m6.family, ThreadFamily.metricCoarse);
      expect(m6.majorDiameterMm, 6.0);
      expect(m6.pitchMm, 1.0);
      expect(m6.cutTapDrillMm, 5.0);
      expect(m6.rollTapDrillMm, 5.55);
      expect(m6.pitchDiameterMm, closeTo(5.350, 0.001));
      expect(m6.minorDiameterMm, closeTo(4.917, 0.001));
      expect(m6.clearance?.fineMm, 6.4);
      expect(m6.clearance?.mediumMm, 6.6);
      expect(m6.clearance?.coarseMm, 7.0);
      expect(m6.counterbore?.diameterMm, 11.0);
      expect(m6.counterbore?.depthMm, 6.4);
      expect(m6.flankAngleDeg, 60);

      final m8 = ThreadCatalog.findByDesignation('M8')!;
      expect(m8.pitchMm, 1.25);
      expect(m8.cutTapDrillMm, 6.8);
      expect(m8.clearance?.mediumMm, 9.0);

      final m10 = ThreadCatalog.findByDesignation('M10')!;
      expect(m10.pitchMm, 1.5);
      expect(m10.cutTapDrillMm, 8.5);
      expect(m10.clearance?.mediumMm, 11.0);

      final m12 = ThreadCatalog.findByDesignation('M12')!;
      expect(m12.pitchMm, 1.75);
      expect(m12.cutTapDrillMm, 10.2);
      expect(m12.clearance?.mediumMm, 13.5);
    });

    test('ISO Metric Fine golden values (M10×1.25, M12×1.5)', () {
      final m10x125 = ThreadCatalog.findByDesignation('M10x1.25')!;
      expect(m10x125.family, ThreadFamily.metricFine);
      expect(m10x125.majorDiameterMm, 10.0);
      expect(m10x125.pitchMm, 1.25);
      expect(m10x125.cutTapDrillMm, 8.8);
      expect(m10x125.pitchDiameterMm, closeTo(9.188, 0.001));
      expect(m10x125.minorDiameterMm, closeTo(8.647, 0.001));

      final m12x15 = ThreadCatalog.findByDesignation('M12×1.5')!;
      expect(m12x15.cutTapDrillMm, 10.5);
      expect(m12x15.clearance?.mediumMm, 13.5);
    });

    test('Gas threads — BSPP (G), BSPT (R), and NPT golden values', () {
      final g18 = ThreadCatalog.findByDesignation('G 1/8"')!;
      expect(g18.family, ThreadFamily.bspp);
      expect(g18.majorDiameterMm, 9.728);
      expect(g18.pitchMm, 0.907);
      expect(g18.tpi, 28);
      expect(g18.cutTapDrillMm, 8.8);
      expect(g18.flankAngleDeg, 55);
      expect(g18.isTapered, isFalse);

      final g12 = ThreadCatalog.findByDesignation('G 1/2"')!;
      expect(g12.majorDiameterMm, 20.955);
      expect(g12.tpi, 14);
      expect(g12.cutTapDrillMm, 19.0);
      expect(g12.clearance?.mediumMm, 22.0);

      final r14 = ThreadCatalog.findByDesignation('R 1/4"')!;
      expect(r14.family, ThreadFamily.bspt);
      expect(r14.tpi, 19);
      expect(r14.cutTapDrillMm, 11.4);
      expect(r14.flankAngleDeg, 55);
      expect(r14.taperRatio, '1:16');
      expect(r14.isTapered, isTrue);

      final npt12 = ThreadCatalog.findByDesignation('1/2" NPT')!;
      expect(npt12.family, ThreadFamily.npt);
      expect(npt12.majorDiameterMm, 21.336);
      expect(npt12.tpi, 14);
      expect(npt12.cutTapDrillMm, 18.0);
      expect(npt12.flankAngleDeg, 60);
      expect(npt12.taperRatio, '1:16');
    });
  });

  group('ThreadCatalog — Physical Geometry Invariants & Search', () {
    test('every thread satisfies physical diameter ordering invariants', () {
      expect(ThreadCatalog.allThreads.length, greaterThan(80));
      for (final spec in ThreadCatalog.allThreads) {
        expect(
          spec.minorDiameterMm,
          lessThan(spec.pitchDiameterMm),
          reason: '${spec.designation}: minor < pitch',
        );
        expect(
          spec.pitchDiameterMm,
          lessThan(spec.majorDiameterMm),
          reason: '${spec.designation}: pitch < major',
        );
        expect(
          spec.cutTapDrillMm,
          lessThan(spec.pitchDiameterMm),
          reason: '${spec.designation}: predrill < pitch',
        );
        expect(
          spec.cutTapRange.minMm,
          lessThanOrEqualTo(spec.cutTapRange.recommendedMm),
          reason: '${spec.designation}: cut min <= rec',
        );
        expect(
          spec.cutTapRange.recommendedMm,
          lessThanOrEqualTo(spec.cutTapRange.maxMm),
          reason: '${spec.designation}: cut rec <= max',
        );
        expect(
          spec.chamferDiameterMm,
          greaterThan(spec.majorDiameterMm),
          reason: '${spec.designation}: chamfer > major',
        );
        if (spec.formTapRange != null) {
          final form = spec.formTapRange!;
          expect(
            form.minMm,
            lessThanOrEqualTo(form.recommendedMm),
            reason: '${spec.designation}: form min <= rec',
          );
          expect(
            form.recommendedMm,
            lessThanOrEqualTo(form.maxMm),
            reason: '${spec.designation}: form rec <= max',
          );
          expect(
            form.recommendedMm,
            greaterThan(spec.cutTapDrillMm),
            reason: '${spec.designation}: roll drill > cut drill',
          );
          expect(
            form.maxMm,
            lessThan(spec.majorDiameterMm),
            reason: '${spec.designation}: form max < major',
          );
        }
        if (spec.clearance != null) {
          final c = spec.clearance!;
          expect(c.mediumMm, greaterThan(spec.majorDiameterMm));
          if (c.fineMm != null) {
            expect(c.fineMm!, greaterThan(spec.majorDiameterMm));
            expect(c.fineMm!, lessThan(c.mediumMm));
          }
          if (c.coarseMm != null) {
            expect(c.coarseMm!, greaterThan(c.mediumMm));
          }
        }
      }
    });

    test(
      'verifies ISO 965-1 6H & ISO 228-1 min/max predrill limits and UNC/UNF',
      () {
        final m6 = ThreadCatalog.findByDesignation('M6')!;
        expect(m6.cutTapRange.minMm, closeTo(4.917, 0.001));
        expect(m6.cutTapRange.maxMm, closeTo(5.153, 0.001));
        expect(m6.formTapRange?.minMm, closeTo(5.500, 0.001));
        expect(m6.formTapRange?.maxMm, closeTo(5.600, 0.001));

        final m8 = ThreadCatalog.findByDesignation('M8')!;
        expect(m8.cutTapRange.minMm, closeTo(6.647, 0.001));
        expect(m8.cutTapRange.maxMm, closeTo(6.912, 0.001));
        expect(m8.chamferDiameterMm, 8.3);
        expect(m8.pitchDiameterRange, isNotNull);
        expect(
          m8.pitchDiameterRange!.maxMm,
          greaterThan(m8.pitchDiameterRange!.minMm),
        );

        final g12 = ThreadCatalog.findByDesignation('G 1/2"')!;
        expect(g12.cutTapRange.minMm, 18.631);
        expect(g12.cutTapRange.maxMm, 19.172);

        final unc14 = ThreadCatalog.findByDesignation('1/4"-20 UNC')!;
        expect(unc14.family, ThreadFamily.unc);
        expect(unc14.tpi, 20);
        expect(unc14.cutTapDrillMm, 5.1);

        final unf12 = ThreadCatalog.findByDesignation('1/2"-20 UNF')!;
        expect(unf12.family, ThreadFamily.unf);
        expect(unf12.tpi, 20);
        expect(unf12.cutTapDrillMm, 11.5);

        expect(ThreadCatalog.allThreads.length, greaterThan(140));
      },
    );

    test(
      'search filters by designation, normalized x/×, and predrill size',
      () {
        final byDrill = ThreadCatalog.search(
          family: ThreadFamily.metricCoarse,
          query: '6.8',
        );
        expect(byDrill.map((t) => t.designation), contains('M8'));

        final byFine = ThreadCatalog.search(
          family: ThreadFamily.metricFine,
          query: 'm10x1.25',
        );
        expect(byFine.length, 1);
        expect(byFine.first.designation, 'M10×1.25');

        final byGas = ThreadCatalog.search(
          family: ThreadFamily.bspp,
          query: '1/2',
        );
        expect(byGas.map((t) => t.designation), contains('G 1/2"'));
      },
    );

    test('formatSummary produces concise shop-floor copy string', () {
      final m8 = ThreadCatalog.findByDesignation('M8')!;
      final summary = ThreadCatalog.formatSummary(m8);
      expect(summary, contains('M8'));
      expect(summary, contains('Predrill: Ø6.8 mm (6.647–6.912)'));
      expect(summary, contains('Form Tap: Ø7.4 mm'));
      expect(summary, contains('Clearance (F/M/C): 8.4/9/10 mm'));

      final g12 = ThreadCatalog.findByDesignation('G 1/2"')!;
      final gasSummary = ThreadCatalog.formatSummary(g12);
      expect(gasSummary, contains('G 1/2"'));
      expect(gasSummary, contains('14 TPI'));
      expect(gasSummary, contains('Predrill: Ø19 mm'));
    });
  });
}
