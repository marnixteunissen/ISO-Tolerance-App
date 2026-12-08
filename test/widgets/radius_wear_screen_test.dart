import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iso_tolerance_app/main.dart';
import 'package:iso_tolerance_app/state/calculator_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpApp(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues(const <String, Object>{});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const IsoToleranceApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'navigates to Wear tab, syncs Ø25 H7, adjusts aim preset, supports drawers/custom mode, and copies summary',
    (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText =
                (call.arguments as Map<Object?, Object?>)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await _pumpApp(tester);

      // Default tab is Fits with required keys.
      expect(find.byKey(const Key('nominal_input')), findsOneWidget);

      // Switch to Wear tab.
      await tester.tap(find.byKey(const Key('nav_tab_wear')));
      await tester.pumpAndSettle();

      // Synced with default Ø25 H7 (25.000 – 25.021), probed 25.002, aim 50% (25.0105)
      // ΔR = (25.002 - 25.0105) / 2 = -0.00425 -> -0.0043 mm
      expect(find.text('Ø25 H7'), findsOneWidget);
      expect(find.byKey(const Key('tolerance_band_bar')), findsOneWidget);
      expect(find.text('-0.0043'), findsOneWidget);

      // Open Setup drawer and enter current tool radius wear (-0.010) -> New R = -0.0143 mm
      await tester.tap(find.byKey(const Key('wear_setup_trigger')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('wear_current_input')),
        '-0.010',
      );
      await tester.pumpAndSettle();
      expect(find.text('-0.0143 mm'), findsOneWidget);

      // Close Setup drawer.
      await tester.tap(find.byKey(const Key('wear_setup_trigger')));
      await tester.pumpAndSettle();

      // Tap 75% aim preset -> target = 25.01575, ΔR = (25.002 - 25.01575)/2 = -0.006875 -> -0.0069
      await tester.tap(find.byKey(const Key('wear_aim_preset_75')));
      await tester.pumpAndSettle();
      expect(find.text('-0.0069'), findsOneWidget);

      // Copy summary.
      await tester.ensureVisible(find.byKey(const Key('copy_wear_btn')));
      await tester.tap(find.byKey(const Key('copy_wear_btn')));
      await tester.pumpAndSettle();
      expect(copiedText, contains('Ø25 H7 (Hole)'));
      expect(copiedText, contains('ΔR Wear: -0.0069 mm'));

      // Open Target drawer and switch to Custom tolerance + Boss mode.
      await tester.ensureVisible(find.byKey(const Key('wear_target_trigger')));
      await tester.tap(find.byKey(const Key('wear_target_trigger')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wear_source_custom')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wear_feature_boss')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('wear_custom_nominal_input')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'supports pre-finish radial stock, programmed nominal, and quick-zero reset for finish pass',
    (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.byKey(const Key('nav_tab_wear')));
      await tester.pumpAndSettle();

      // Ø25 H7 (25.000–25.021, Aim 50% = 25.0105)
      // Programmed Nominal 25.000, Radial Stock 0.050, Probed 24.8940
      await tester.enterText(
        find.byKey(const Key('wear_measured_input')),
        '24.8940',
      );
      await tester.tap(find.byKey(const Key('wear_setup_trigger')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('wear_prog_nominal_input')),
        '25.000',
      );
      await tester.enterText(
        find.byKey(const Key('wear_prog_stock_input')),
        '0.050',
      );
      await tester.pumpAndSettle();

      expect(find.text('-0.0083'), findsOneWidget);
      expect(find.text('Ø24.9940 mm'), findsOneWidget);
      expect(find.text('Ø24.9000 mm'), findsOneWidget);

      // Tap quick-zero stock button for second/spring finish pass
      await tester.tap(find.byKey(const Key('wear_clear_stock_btn')));
      await tester.enterText(
        find.byKey(const Key('wear_measured_input')),
        '25.0060',
      );
      await tester.pumpAndSettle();

      // ΔR = (25.0060 - 25.0105) / 2 = -0.00225 -> -0.0023
      expect(find.text('-0.0023'), findsOneWidget);
    },
  );
}
