import 'package:material_ui/material_ui.dart';

import '../theme/iso_theme_tokens.dart';

/// Interactive horizontal vernier ruler for scrubbing the nominal diameter (`0.5–500 mm`).
class VernierScrubber extends StatefulWidget {
  const VernierScrubber({
    super.key,
    required this.nominalMm,
    required this.stepLabel,
    required this.onChanged,
  });

  final double nominalMm;
  final String? stepLabel;
  final ValueChanged<double> onChanged;

  @override
  State<VernierScrubber> createState() => _VernierScrubberState();
}

class _VernierScrubberState extends State<VernierScrubber> {
  static const double _pxPerMm = 14.0;

  double _dragStartNominal = 25.0;
  double _dragAccumulatedDx = 0.0;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Drag ruler to scrub Ø',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: tokens.textMuted),
                ),
              ),
              if (widget.stepLabel != null) ...[
                const SizedBox(width: IsoSpacing.sm),
                Text(
                  'Step ${widget.stepLabel}',
                  style: IsoTypography.mono(tokens.textMuted, fontSize: 10.5),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: IsoSpacing.xxs),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (_) {
            _dragStartNominal = widget.nominalMm;
            _dragAccumulatedDx = 0.0;
          },
          onHorizontalDragUpdate: (details) {
            _dragAccumulatedDx += details.delta.dx;
            final next = _dragStartNominal - (_dragAccumulatedDx / _pxPerMm);
            widget.onChanged(next);
          },
          child: Container(
            height: 30,
            decoration: BoxDecoration(
              color: tokens.surfaceRecessed,
              borderRadius: BorderRadius.circular(IsoRadii.track),
              border: Border.all(color: tokens.borderHairline),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _VernierRulerPainter(
                      nominalMm: widget.nominalMm,
                      tickColor: tokens.rulerTick,
                      majorColor: tokens.rulerMajor,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.center,
                  child: Container(width: 2, color: tokens.accentIndicator),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VernierRulerPainter extends CustomPainter {
  const _VernierRulerPainter({
    required this.nominalMm,
    required this.tickColor,
    required this.majorColor,
  });

  final double nominalMm;
  final Color tickColor;
  final Color majorColor;

  static const double _pxPerMm = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2.0;
    final visibleHalfMm = (centerX / _pxPerMm).ceil() + 2;
    final startMm = (nominalMm.floor() - visibleHalfMm).clamp(0, 500);
    final endMm = (nominalMm.ceil() + visibleHalfMm).clamp(0, 500);

    final minorPaint = Paint()
      ..color = tickColor
      ..strokeWidth = 1.0;
    final majorPaint = Paint()
      ..color = majorColor
      ..strokeWidth = 1.3;

    for (var m = startMm; m <= endMm; m++) {
      final x = centerX + (m - nominalMm) * _pxPerMm;
      if (x < -12 || x > size.width + 12) {
        continue;
      }
      final isMajor = m % 5 == 0;
      final tickH = isMajor ? 11.0 : 6.0;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height - tickH),
        isMajor ? majorPaint : minorPaint,
      );

      if (isMajor) {
        final painter = TextPainter(
          text: TextSpan(
            text: '$m',
            style: IsoTypography.mono(majorColor, fontSize: 8.5),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(canvas, Offset(x - painter.width / 2.0, 2.0));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _VernierRulerPainter oldDelegate) =>
      oldDelegate.nominalMm != nominalMm ||
      oldDelegate.tickColor != tickColor ||
      oldDelegate.majorColor != majorColor;
}
