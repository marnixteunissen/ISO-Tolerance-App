import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../state/app_shell_providers.dart';
import '../theme/iso_theme_tokens.dart';
import 'calculator_screen.dart';
import 'radius_wear_screen.dart';
import 'thread_standards_screen.dart';

/// Root navigation shell switching between the ISO 286 Fits calculator
/// (default landing screen), the Thread Standards reference, and the
/// CNC Radius Wear compensation calculator.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTab = ref.watch(activeTabProvider);
    final tabNotifier = ref.read(activeTabProvider.notifier);
    final tokens = context.isoTokens;

    return Scaffold(
      backgroundColor: tokens.surfaceCanvas,
      body: IndexedStack(
        index: activeTab.index,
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
                        iconWidget: Icon(
                          Icons.straighten_outlined,
                          size: 16,
                          color: activeTab == AppTab.fits
                              ? tokens.accentHole
                              : tokens.textMuted,
                        ),
                        label: 'Fits',
                        selected: activeTab == AppTab.fits,
                        onTap: () => tabNotifier.select(AppTab.fits),
                      ),
                    ),
                    const SizedBox(width: IsoSpacing.xs),
                    Expanded(
                      child: _NavTabButton(
                        key: const Key('nav_tab_threads'),
                        iconWidget: _ThreadProfileIcon(
                          color: activeTab == AppTab.threads
                              ? tokens.accentHole
                              : tokens.textMuted,
                        ),
                        label: 'Threads',
                        selected: activeTab == AppTab.threads,
                        onTap: () => tabNotifier.select(AppTab.threads),
                      ),
                    ),
                    const SizedBox(width: IsoSpacing.xs),
                    Expanded(
                      child: _NavTabButton(
                        key: const Key('nav_tab_wear'),
                        iconWidget: Icon(
                          Icons.tune_outlined,
                          size: 16,
                          color: activeTab == AppTab.wear
                              ? tokens.accentHole
                              : tokens.textMuted,
                        ),
                        label: 'Wear',
                        selected: activeTab == AppTab.wear,
                        onTap: () => tabNotifier.select(AppTab.wear),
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
    required this.iconWidget,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget iconWidget;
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
            iconWidget,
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

/// Custom 60° screw-thread tooth glyph for the Threads navigation tab.
class _ThreadProfileIcon extends StatelessWidget {
  const _ThreadProfileIcon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 16,
      height: 16,
      child: CustomPaint(painter: _ThreadIconPainter(color)),
    );
  }
}

class _ThreadIconPainter extends CustomPainter {
  const _ThreadIconPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Left 60° thread flank teeth
    final left = Path()
      ..moveTo(3.5, 2.0)
      ..lineTo(6.2, 4.0)
      ..lineTo(3.5, 6.0)
      ..lineTo(6.2, 8.0)
      ..lineTo(3.5, 10.0)
      ..lineTo(6.2, 12.0)
      ..lineTo(3.5, 14.0);

    // Right 60° thread flank teeth
    final right = Path()
      ..moveTo(12.5, 2.0)
      ..lineTo(9.8, 4.0)
      ..lineTo(12.5, 6.0)
      ..lineTo(9.8, 8.0)
      ..lineTo(12.5, 10.0)
      ..lineTo(9.8, 12.0)
      ..lineTo(12.5, 14.0);

    canvas.drawPath(left, paint);
    canvas.drawPath(right, paint);
  }

  @override
  bool shouldRepaint(covariant _ThreadIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
