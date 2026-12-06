import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iso_tolerance_app/domain/iso286/iso286.dart';
import 'package:iso_tolerance_app/main.dart';
import 'package:iso_tolerance_app/state/calculator_providers.dart';
import 'package:iso_tolerance_app/ui/widgets/visual_fit_diagram.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _pumpCalculatorApp(
  WidgetTester tester, {
  Map<String, Object> initialPrefs = const <String, Object>{},
}) async {
  SharedPreferences.setMockInitialValues(initialPrefs);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const IsoToleranceApp(),
    ),
  );
  await tester.pumpAndSettle();
  return prefs;
}

void main() {
  testWidgets(
    'renders default Ø25 H7/g6 on first launch with all required widget keys',
    (tester) async {
      await _pumpCalculatorApp(tester);

      expect(find.byKey(const Key('nominal_input')), findsOneWidget);
      expect(find.byKey(const Key('hole_selector')), findsOneWidget);
      expect(find.byKey(const Key('shaft_selector')), findsOneWidget);
      expect(find.byKey(const Key('visual_fit_diagram')), findsOneWidget);
      expect(find.byKey(const Key('copy_result_btn')), findsOneWidget);

      final nominalField = tester.widget<TextField>(
        find.byKey(const Key('nominal_input')),
      );
      expect(nominalField.controller?.text, '25');

      expect(find.text('Clearance'), findsOneWidget);
      expect(find.text('+7 to +41 µm'), findsOneWidget);
      expect(find.text('Hole H7'), findsOneWidget);
      expect(find.text('+21 / 0'), findsOneWidget);
      expect(find.text('25.0105'), findsOneWidget);
      expect(find.text('25.000 – 25.021'), findsOneWidget);

      expect(find.text('Shaft g6'), findsOneWidget);
      expect(find.text('-7 / -20'), findsOneWidget);
      expect(find.text('24.9865'), findsOneWidget);
      expect(find.text('24.980 – 24.993'), findsOneWidget);
    },
  );

  testWidgets(
    'changing diameter and shaft class updates fit results and diagram',
    (tester) async {
      await _pumpCalculatorApp(tester);

      final initialPaint = tester.widget<CustomPaint>(
        find.byKey(const Key('visual_fit_diagram_canvas')),
      );
      final initialPainter = initialPaint.painter! as VisualFitDiagramPainter;
      expect(initialPainter.fitResult?.combinedFit?.fitType, FitType.clearance);

      // Switch to Ø40 H7/k6 (Transition golden vector)
      await tester.enterText(find.byKey(const Key('nominal_input')), '40');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('shaft_selector')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('k6').first);
      await tester.pumpAndSettle();

      expect(find.text('Transition'), findsOneWidget);
      expect(find.text('40.000 – 40.025'), findsOneWidget);
      expect(find.text('40.002 – 40.018'), findsOneWidget);
      expect(find.text('−18 / +23 µm'), findsOneWidget);

      // Switch to Ø25 H7/p6 (Interference golden vector)
      await tester.enterText(find.byKey(const Key('nominal_input')), '25');
      await tester.pumpAndSettle();
      await tester.tap(find.text('p6').first);
      await tester.pumpAndSettle();

      expect(find.text('Interference'), findsOneWidget);
      expect(find.text('25.022 – 25.035'), findsOneWidget);
      expect(find.text('−1 to −35 µm'), findsOneWidget);

      final updatedPaint = tester.widget<CustomPaint>(
        find.byKey(const Key('visual_fit_diagram_canvas')),
      );
      final updatedPainter = updatedPaint.painter! as VisualFitDiagramPainter;
      expect(
        updatedPainter.fitResult?.combinedFit?.fitType,
        FitType.interference,
      );
      expect(updatedPainter.shouldRepaint(initialPainter), isTrue);
    },
  );

  testWidgets('supports Hole-only and Shaft-only modes via None toggle', (
    tester,
  ) async {
    await _pumpCalculatorApp(tester);

    // Switch to Hole-only (clear Shaft)
    await tester.tap(find.byKey(const Key('shaft_selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('clear_shaft_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Hole Only'), findsOneWidget);
    expect(find.text('Hole Profile (µm)'), findsOneWidget);
    expect(find.text('25.0105'), findsOneWidget);
    expect(find.text('Not selected'), findsOneWidget);

    // Re-enable shaft g6, then switch to Shaft-only (clear Hole)
    await tester.tap(find.text('g6').first);
    await tester.pumpAndSettle();
    expect(find.text('Clearance'), findsOneWidget);

    await tester.tap(find.byKey(const Key('hole_selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('clear_hole_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Shaft Only'), findsOneWidget);
    expect(find.text('Shaft Profile (µm)'), findsOneWidget);
    expect(find.text('24.9865'), findsOneWidget);
    expect(find.text('Not selected'), findsOneWidget);
  });

  testWidgets(
    'shows inline validation error for out-of-range nominal diameter',
    (tester) async {
      await _pumpCalculatorApp(tester);

      for (final invalid in <String>['0', '-5', '500.1', '']) {
        await tester.enterText(find.byKey(const Key('nominal_input')), invalid);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('validation_error_text')), findsOneWidget);
        final copyBtn = tester.widget<ElevatedButton>(
          find.byKey(const Key('copy_result_btn')),
        );
        expect(copyBtn.onPressed, isNull);
      }

      // Recover with valid diameter
      await tester.enterText(find.byKey(const Key('nominal_input')), '25');
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('validation_error_text')), findsNothing);
      final copyBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('copy_result_btn')),
      );
      expect(copyBtn.onPressed, isNotNull);
    },
  );

  testWidgets('persists nominal diameter and classes across app restarts', (
    tester,
  ) async {
    final prefs = await _pumpCalculatorApp(tester);

    await tester.enterText(find.byKey(const Key('nominal_input')), '40');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('hole_selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('H8').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('shaft_selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('f7').first);
    await tester.pumpAndSettle();

    // Simulate cold restart with a brand new ProviderScope backed by the same SharedPreferences
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const IsoToleranceApp(),
      ),
    );
    await tester.pumpAndSettle();

    final nominalField = tester.widget<TextField>(
      find.byKey(const Key('nominal_input')),
    );
    expect(nominalField.controller?.text, '40');
    expect(find.text('Hole H8'), findsOneWidget);
    expect(find.text('Shaft f7'), findsOneWidget);
  });

  testWidgets('copies formatted engineering summary and shows confirmation', (
    tester,
  ) async {
    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    await _pumpCalculatorApp(tester);

    final copyBtnFinder = find.byKey(const Key('copy_result_btn'));
    await tester.ensureVisible(copyBtnFinder);
    await tester.tap(copyBtnFinder);
    await tester.pumpAndSettle();

    const expected =
        'Ø25 H7/g6 | Hole: 25.000–25.021 | Shaft: 24.980–24.993 | '
        'Clearance: +0.007 to +0.041 mm';
    expect(copiedText, expected);
    expect(find.text('Copied: $expected'), findsOneWidget);
  });
}
