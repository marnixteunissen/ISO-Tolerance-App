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
    'supports 1-tap Fits <-> Wear handoff, Hole/Boss auto-sync, inline Current R, aim editing, and corner copy',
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

      // 1-tap handoff from Fits Hole column -> Wear tab.
      await tester.ensureVisible(
        find.byKey(const Key('fits_to_wear_hole_btn')),
      );
      await tester.tap(find.byKey(const Key('fits_to_wear_hole_btn')));
      await tester.pumpAndSettle();

      // Synced with default Ø25 H7 (25.000 – 25.021), probed 25.002, aim 50% (25.0105)
      // ΔR = (25.002 - 25.0105) / 2 = -0.00425 -> -0.0043 mm
      expect(find.text('Ø25 H7 ›'), findsOneWidget);
      expect(find.byKey(const Key('tolerance_band_bar')), findsOneWidget);
      expect(find.text('-0.0043'), findsOneWidget);

      // Enter inline current tool radius wear (-0.010) -> New R = -0.0143 mm
      await tester.ensureVisible(find.byKey(const Key('wear_current_input')));
      await tester.enterText(
        find.byKey(const Key('wear_current_input')),
        '-0.010',
      );
      await tester.pumpAndSettle();
      expect(find.text('New R: -0.0143 mm'), findsOneWidget);

      // Edit target aim to 75% -> target = 25.01575, ΔR = -0.0069
      await tester.ensureVisible(find.byKey(const Key('wear_aim_input')));
      await tester.enterText(find.byKey(const Key('wear_aim_input')), '75');
      await tester.pumpAndSettle();
      expect(find.text('-0.0069'), findsOneWidget);

      // Copy summary from compact corner icon button.
      await tester.ensureVisible(find.byKey(const Key('copy_wear_btn')));
      await tester.tap(find.byKey(const Key('copy_wear_btn')));
      await tester.pumpAndSettle();
      expect(copiedText, contains('Ø25 H7 (Hole)'));
      expect(copiedText, contains('ΔR Wear: -0.0069 mm'));

      // Toggle Boss -> automatically pulls Fits' Shaft class (Ø25 g6).
      await tester.tap(find.byKey(const Key('wear_feature_boss')));
      await tester.pumpAndSettle();
      expect(find.text('Ø25 g6 ›'), findsOneWidget);

      // Tap spec badge -> jumps back to Fits tab.
      await tester.tap(find.byKey(const Key('wear_edit_in_fits_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('nominal_input')), findsOneWidget);
    },
  );

  testWidgets(
    'supports pre-finish wall stock, Stock <-> Prog Ø toggle, and caliper quick-zero reset',
    (tester) async {
      await _pumpApp(tester);

      await tester.tap(find.byKey(const Key('nav_tab_wear')));
      await tester.pumpAndSettle();

      // Ø25 H7 (25.000–25.021, Aim 50% = 25.0105)
      // Radial Stock 0.050, Probed 24.8940 -> Expected finish 24.9940 -> ΔR = -0.0083
      await tester.enterText(
        find.byKey(const Key('wear_prog_stock_input')),
        '0.050',
      );
      await tester.enterText(
        find.byKey(const Key('wear_measured_input')),
        '24.8940',
      );
      await tester.pumpAndSettle();
      expect(find.text('-0.0083'), findsOneWidget);

      // Focus stock cell and tap caliper quick action ('Set 0 (Finish)')
      await tester.tap(find.byKey(const Key('wear_cell_stock')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('wear_caliper_quick_btn')));
      await tester.enterText(
        find.byKey(const Key('wear_measured_input')),
        '25.0060',
      );
      await tester.pumpAndSettle();

      // ΔR = (25.0060 - 25.0105) / 2 = -0.00225 -> -0.0023
      expect(find.text('-0.0023'), findsOneWidget);

      // Toggle Wall Stock <-> Prog Ø mode
      await tester.tap(find.byKey(const Key('wear_stock_mode_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('PROG Ø'), findsOneWidget);
    },
  );
}
