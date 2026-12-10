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
    'navigates to Threads tab, spins families/threads, toggles Cut/Form strategy, inspects norm tabs, and copies summary',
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

      // Default tab is still Fits calculator with all required keys.
      expect(find.byKey(const Key('nominal_input')), findsOneWidget);

      // Navigate to Threads tab.
      await tester.tap(find.byKey(const Key('nav_tab_threads')));
      await tester.pumpAndSettle();

      // Default selected thread is M8 (predrill Ø6.8, ISO 6H 6.647–6.912, pitch 1.25 mm).
      expect(find.byKey(const Key('thread_profile_diagram')), findsOneWidget);
      expect(find.byKey(const Key('thread_detail_card')), findsOneWidget);
      expect(find.text('Ø6.8'), findsOneWidget);
      expect(find.text('6.647 – 6.912 mm'), findsWidgets);
      expect(find.text('1.25 mm'), findsOneWidget);

      // Toggle Cut -> Form Tap strategy.
      await tester.tap(find.byKey(const Key('thread_strategy_form')));
      await tester.pumpAndSettle();
      expect(find.text('Ø7.4'), findsOneWidget);

      // Toggle back to Cut Tap strategy.
      await tester.tap(find.byKey(const Key('thread_strategy_cut')));
      await tester.pumpAndSettle();
      expect(find.text('Ø6.8'), findsOneWidget);

      // Inspect Clearance tab (ISO 273 + DIN 974-1 SHCS counterbore).
      await tester.ensureVisible(find.byKey(const Key('thread_spec_tab_clr')));
      await tester.tap(find.byKey(const Key('thread_spec_tab_clr')));
      await tester.pumpAndSettle();
      expect(find.text('Ø9'), findsOneWidget);
      expect(find.text('Ø15 × 8.6 mm'), findsOneWidget);

      // Inspect Core Limits tab (Cut vs Form comparison).
      await tester.tap(find.byKey(const Key('thread_spec_tab_core')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('thread_form_tap_card')), findsOneWidget);

      // Spin Family drum from M Coarse (0) -> BSPP (G) (2) and Thread drum from G 1/8" (0) -> G 1/2" (3).
      // (Account for Flutter's 18px kTouchSlop on 34px itemExtent wheels.)
      await tester.ensureVisible(find.byKey(const Key('thread_family_wheel')));
      await tester.drag(
        find.byKey(const Key('thread_family_wheel')),
        const Offset(0, -86),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const Key('thread_size_wheel')),
        const Offset(0, -120),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ø19'), findsOneWidget);
      expect(find.text('18.631 – 19.172 mm'), findsWidgets);
      expect(find.text('14 TPI'), findsOneWidget);

      // Copy summary via compact corner icon button.
      await tester.ensureVisible(find.byKey(const Key('copy_thread_btn')));
      await tester.tap(find.byKey(const Key('copy_thread_btn')));
      await tester.pumpAndSettle();

      expect(copiedText, contains('G 1/2"'));
      expect(copiedText, contains('Predrill: Ø19 mm'));
    },
  );
}
