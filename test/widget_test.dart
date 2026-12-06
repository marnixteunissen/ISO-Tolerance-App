import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iso_tolerance_app/main.dart';
import 'package:iso_tolerance_app/state/calculator_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('IsoToleranceApp launches with default Ø25 H7/g6 calculator', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const IsoToleranceApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('nominal_input')), findsOneWidget);
    expect(find.text('ISO 286-2'), findsOneWidget);
    expect(find.text('Clearance'), findsOneWidget);
  });
}
