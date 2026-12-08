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
    'navigates to Threads tab, toggles Cut/Form tap, switches families, searches, inspects tabs, and copies summary',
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

      // Default selected thread is M8 (predrill Ø6.8, ISO 6H 6.647–6.912, chamfer Ø8.3, form tap Ø7.4).
      expect(find.byKey(const Key('thread_profile_diagram')), findsOneWidget);
      expect(find.byKey(const Key('thread_detail_card')), findsOneWidget);
      expect(find.text('Ø6.8'), findsOneWidget);
      expect(find.text('6.647 – 6.912 mm'), findsWidgets);
      expect(find.byKey(const Key('thread_form_tap_card')), findsOneWidget);
      expect(find.text('Ø7.4 mm'), findsOneWidget);
      expect(find.text('Ø8.3'), findsOneWidget);
      expect(find.text('Pitch 1.25 mm'), findsOneWidget);

      // Toggle Cut -> Form tap mode via callout pill button.
      await tester.tap(find.byKey(const Key('thread_tap_mode_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Ø7.4'), findsOneWidget);

      // Toggle back to Cut tap mode.
      await tester.tap(find.byKey(const Key('thread_tap_mode_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Ø6.8'), findsOneWidget);

      // Switch to Clearance spec tab to verify ISO 273 & SHCS counterbore.
      await tester.ensureVisible(find.byKey(const Key('thread_spec_tab_clr')));
      await tester.tap(find.byKey(const Key('thread_spec_tab_clr')));
      await tester.pumpAndSettle();
      expect(find.text('Ø9'), findsOneWidget);
      expect(find.text('Ø15 × 8.6 mm'), findsOneWidget);

      // Open Family drawer and switch to Metric Fine.
      await tester.ensureVisible(
        find.byKey(const Key('thread_family_trigger')),
      );
      await tester.tap(find.byKey(const Key('thread_family_trigger')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('thread_family_MF')));
      await tester.pumpAndSettle();

      // Open Thread size drawer and search for M10x1.25.
      await tester.tap(find.byKey(const Key('thread_size_trigger')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('thread_search_input')),
        'M10x1.25',
      );
      await tester.pumpAndSettle();
      expect(find.text('Ø8.8'), findsOneWidget);

      // Clear search, close drawer, switch to BSPP (G) gas threads, select G 1/2" from rail.
      await tester.enterText(find.byKey(const Key('thread_search_input')), '');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('thread_family_trigger')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('thread_family_G')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('thread_item_G 1/2"')));
      await tester.pumpAndSettle();

      expect(find.text('Ø19'), findsOneWidget);
      expect(find.text('18.631 – 19.172 mm'), findsWidgets);
      expect(find.text('14 TPI'), findsOneWidget);

      // Copy summary.
      await tester.ensureVisible(find.byKey(const Key('copy_thread_btn')));
      await tester.tap(find.byKey(const Key('copy_thread_btn')));
      await tester.pumpAndSettle();

      expect(copiedText, contains('G 1/2"'));
      expect(copiedText, contains('Predrill: Ø19 mm'));
    },
  );
}
