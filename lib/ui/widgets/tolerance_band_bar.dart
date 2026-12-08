import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/wear/wear.dart';
import '../theme/iso_theme_tokens.dart';

/// Visual tolerance band diagram showing Min/Max limits, target aim point,
/// and where the probed diameter sits relative to the tolerance zone.
class ToleranceBandBar extends StatelessWidget {
  const ToleranceBandBar({super.key, required this.result});

  final WearResult result;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final statusColor = switch (result.status) {
      MeasurementStatus.inTolerance => tokens.fitClearance,
      MeasurementStatus.reworkable => tokens.fitTransition,
      MeasurementStatus.outOfSpec => tokens.fitInterference,
    };

    return Container(
      key: const Key('tolerance_band_bar'),
      padding: const EdgeInsets.all(IsoSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.surfaceDiagram,
        borderRadius: BorderRadius.circular(IsoRadii.panel),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                result.hasPreFinishStock
                    ? 'PREDICTED FINISH BAND'
                    : 'TOLERANCE BAND',
                style: IsoTypography.fieldLabel(tokens.textMuted),
              ),
              Text(
                'Width ${(result.toleranceWidthMm * 1000).toStringAsFixed(1)} µm',
                style: IsoTypography.mono(tokens.textSecondary, fontSize: 10.5),
              ),
            ],
          ),
          const SizedBox(height: IsoSpacing.md),
          SizedBox(
            height: 54,
            child: CustomPaint(
              painter: _ToleranceBandPainter(
                result: result,
                tokens: tokens,
                statusColor: statusColor,
              ),
            ),
          ),
          const SizedBox(height: IsoSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Min ${result.minLimitMm.toStringAsFixed(3)}',
                style: IsoTypography.mono(tokens.textMuted, fontSize: 10.5),
              ),
              Text(
                'Aim ${result.targetDiameterMm.toStringAsFixed(4)}',
                style: IsoTypography.mono(
                  tokens.accentHole,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Max ${result.maxLimitMm.toStringAsFixed(3)}',
                style: IsoTypography.mono(tokens.textMuted, fontSize: 10.5),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToleranceBandPainter extends CustomPainter {
  const _ToleranceBandPainter({
    required this.result,
    required this.tokens,
    required this.statusColor,
  });

  final WearResult result;
  final IsoThemeTokens tokens;
  final Color statusColor;

  @override
  void paint(Canvas canvas, Size size) {
    final width = result.toleranceWidthMm;
    final pad = math.max(width * 0.35, 0.005);
    final plotted = result.predictedFinishDiameterMm;
    final viewMin = math.min(result.minLimitMm, plotted) - pad;
    final viewMax = math.max(result.maxLimitMm, plotted) + pad;
    final span = math.max(viewMax - viewMin, 1e-6);

    double xOf(double d) => ((d - viewMin) / span) * size.width;

    const trackTop = 18.0;
    const trackHeight = 18.0;
    const trackCenterY = trackTop + trackHeight / 2;

    // Background ruler track
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, trackTop, size.width, trackHeight),
      const Radius.circular(6),
    );
    canvas.drawRRect(bgRect, Paint()..color = tokens.surfaceRecessed);

    // Tolerance zone band [minLimitMm, maxLimitMm]
    final minX = xOf(result.minLimitMm);
    final maxX = xOf(result.maxLimitMm);
    final bandWidth = math.max(maxX - minX, 3.0);
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(minX, trackTop, bandWidth, trackHeight),
      const Radius.circular(4),
    );
    canvas.drawRRect(bandRect, Paint()..color = tokens.accentHoleFill);
    canvas.drawRRect(
      bandRect,
      Paint()
        ..color = tokens.accentHole
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Target aim vertical marker
    final aimX = xOf(result.targetDiameterMm);
    canvas.drawLine(
      Offset(aimX, trackTop - 5),
      Offset(aimX, trackTop + trackHeight + 5),
      Paint()
        ..color = tokens.accentHole
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Probed / Predicted finish marker + connecting error line
    final measX = xOf(plotted).clamp(6.0, size.width - 6.0);
    final arrowPaint = Paint()
      ..color = statusColor
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;

    if ((measX - aimX).abs() > 2) {
      canvas.drawLine(
        Offset(measX, trackCenterY),
        Offset(aimX, trackCenterY),
        arrowPaint,
      );
    }

    canvas.drawCircle(
      Offset(measX, trackCenterY),
      5.5,
      Paint()..color = statusColor,
    );
    canvas.drawCircle(
      Offset(measX, trackCenterY),
      5.5,
      Paint()
        ..color = tokens.surfaceDiagram
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _ToleranceBandPainter oldDelegate) {
    return oldDelegate.result.minLimitMm != result.minLimitMm ||
        oldDelegate.result.maxLimitMm != result.maxLimitMm ||
        oldDelegate.result.targetDiameterMm != result.targetDiameterMm ||
        oldDelegate.result.predictedFinishDiameterMm !=
            result.predictedFinishDiameterMm ||
        oldDelegate.tokens != tokens;
  }
}
