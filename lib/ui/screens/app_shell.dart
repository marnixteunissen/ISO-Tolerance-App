import 'package:material_ui/material_ui.dart';

import '../theme/iso_theme_tokens.dart';
import 'calculator_screen.dart';
import 'radius_wear_screen.dart';
import 'thread_standards_screen.dart';

/// Root navigation shell switching between the ISO 286 Fits calculator
/// (default landing screen), the Thread Standards reference, and the
/// CNC Radius Wear compensation calculator.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Scaffold(
      backgroundColor: tokens.surfaceCanvas,
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          CalculatorScreen(),
          ThreadStandardsScreen(),
          RadiusWearScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          border: Border(top: BorderSide(color: tokens.borderHairline)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: IsoSpacing.xxl,
                  vertical: IsoSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _NavTabButton(
                        key: const Key('nav_tab_fits'),
                        icon: Icons.straighten_outlined,
                        label: 'Fits',
                        selected: _currentIndex == 0,
                        onTap: () => setState(() => _currentIndex = 0),
                      ),
                    ),
                    const SizedBox(width: IsoSpacing.xs),
                    Expanded(
                      child: _NavTabButton(
                        key: const Key('nav_tab_threads'),
                        icon: Icons.format_list_bulleted_outlined,
                        label: 'Threads',
                        selected: _currentIndex == 1,
                        onTap: () => setState(() => _currentIndex = 1),
                      ),
                    ),
                    const SizedBox(width: IsoSpacing.xs),
                    Expanded(
                      child: _NavTabButton(
                        key: const Key('nav_tab_wear'),
                        icon: Icons.tune_outlined,
                        label: 'Wear',
                        selected: _currentIndex == 2,
                        onTap: () => setState(() => _currentIndex = 2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  const _NavTabButton({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final fg = selected ? tokens.accentHole : tokens.textMuted;
    return InkWell(
      borderRadius: BorderRadius.circular(IsoRadii.field),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? tokens.accentHoleFill : Colors.transparent,
          borderRadius: BorderRadius.circular(IsoRadii.field),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: IsoSpacing.xxs),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
