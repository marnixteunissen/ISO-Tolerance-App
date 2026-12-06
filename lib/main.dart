import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'state/calculator_providers.dart';
import 'ui/screens/calculator_screen.dart';
import 'ui/theme/iso_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const IsoToleranceApp(),
    ),
  );
}

/// Root widget for the ISO 286 Tolerance & Fit Companion.
class IsoToleranceApp extends ConsumerWidget {
  const IsoToleranceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(
      calculatorProvider.select((state) => state.themeMode),
    );

    return MaterialApp(
      title: 'ISO Tolerance & Fit',
      debugShowCheckedModeBanner: false,
      theme: IsoTheme.light(),
      darkTheme: IsoTheme.dark(),
      themeMode: themeMode,
      home: const CalculatorScreen(),
    );
  }
}
