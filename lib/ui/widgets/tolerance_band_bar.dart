import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/wear/wear.dart';
import '../../state/wear_providers.dart';
import '../theme/iso_theme_tokens.dart';

/// Full-bleed technical CNC cutter-wall & tolerance band diagram matching
/// `design/mockups/07_unified_radius_wear.html` and `VisualFitDiagram`.
///
/// Top half illustrates G41/G42 cutter-to-wall geometry (internal bore vs
/// external boss, optional pre-finish stock strip, and directional `ΔR` shift).
/// Bottom half plots the proportional `[minLimitMm, maxLimitMm]` zone, aim
/// target needle, and probed / predicted finish diameter.
class ToleranceBandBar extends StatelessWidget {
  const ToleranceBandBar({
    super.key,
    required this.result,
    required this.toleranceLabel,
    this.showHatching = true,
    this.onToggleHatching,
  });

  final WearResult result;
  final String toleranceLabel;
  final bool showHatching;
  final VoidCallback? onToggleHatching;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final statusColor = switch (result.status) {
      MeasurementStatus.inTolerance => tokens.fitClearance,
      MeasurementStatus.reworkable => tokens.fitTransition,
      MeasurementStatus.outOfSpec => tokens.fitInterference,
    };
    final wearColor = switch (result.direction) {
      WearDirection.onTarget => tokens.fitClearance,
      WearDirection.cutMore => tokens.accentHole,
      WearDirection.cutLess => tokens.fitTransition,
    };

    return Container(
      key: const Key('tolerance_band_bar'),
      decoration: BoxDecoration(
        color: tokens.surfaceDiagram,
        border: Border.symmetric(
          horizontal: BorderSide(color: tokens.borderHairline),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        IsoSpacing.xl,
        IsoSpacing.lg,
        IsoSpacing.xl,
        IsoSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'G41/G42 Cutter Wall & Band',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: tokens.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: IsoSpacing.sm),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Err ${formatSignedWearMicrons(result.diameterErrorMm)}',
                      style: IsoTypography.mono(
                        tokens.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (onToggleHatching != null) ...[
                      const SizedBox(width: IsoSpacing.sm),
                      InkWell(
                        key: const Key('wear_hatch_toggle_btn'),
                        borderRadius: BorderRadius.circular(6),
                        onTap: onToggleHatching,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: tokens.borderHairline),
                          ),
                          child: Text(
                            'Hatch: ${showHatching ? 'On' : 'Off'}',
                            style: TextStyle(
                              fontSize: 10,
                              color: tokens.textMuted,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            height: 196,
            width: double.infinity,
            child: CustomPaint(
              painter: _WearDiagramPainter(
                result: result,
                toleranceLabel: toleranceLabel,
                tokens: tokens,
                statusColor: statusColor,
                wearColor: wearColor,
                showHatching: showHatching,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WearDiagramPainter extends CustomPainter {
  const _WearDiagramPainter({
    required this.result,
    required this.toleranceLabel,
    required this.tokens,
    required this.statusColor,
    required this.wearColor,
    required this.showHatching,
  });

  final WearResult result;
  final String toleranceLabel;
  final IsoThemeTokens tokens;
  final Color statusColor;
  final Color wearColor;
  final bool showHatching;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const padX = 12.0;
    final innerW = w - padX * 2;
    final isHole = result.featureType == FeatureType.hole;

    // -------------------------------------------------------------------------
    // TOP HALF: G41/G42 Cutter-to-Wall Cross Section (y: 6 .. 98)
    // -------------------------------------------------------------------------
    const wallTop = 8.0;
    const wallH = 82.0;
    final wallW = innerW * 0.34;
    final wallRect = isHole
        ? Rect.fromLTWH(padX, wallTop, wallW, wallH)
        : Rect.fromLTWH(w - padX - wallW, wallTop, wallW, wallH);

    final wallRRect = RRect.fromRectAndRadius(
      wallRect,
      const Radius.circular(4),
    );
    canvas.drawRRect(wallRRect, Paint()..color = tokens.surfaceRecessed);
    if (showHatching) {
      _drawDiagonalHatch(canvas, wallRect, tokens.hatchStroke);
    }
    canvas.drawRRect(
      wallRRect,
      Paint()
        ..color = tokens.bodyStroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Optional Pre-Finish Stock allowance strip on the machined face
    const stockW = 15.0;
    if (result.hasPreFinishStock) {
      final stockRect = isHole
          ? Rect.fromLTWH(wallRect.right, wallTop, stockW, wallH)
          : Rect.fromLTWH(wallRect.left - stockW, wallTop, stockW, wallH);
      canvas.drawRect(stockRect, Paint()..color = tokens.accentHoleFill);
      canvas.drawRect(
        stockRect,
        Paint()
          ..color = tokens.accentHole
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      canvas.save();
      canvas.translate(stockRect.center.dx, stockRect.center.dy);
      canvas.rotate(-math.pi / 2);
      _drawText(
        canvas,
        'STOCK',
        Offset.zero,
        IsoTypography.mono(
          tokens.accentHole,
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
        ),
        alignCenter: true,
      );
      canvas.restore();
    }

    // Wall labels
    final wallTextX = wallRect.left + 8;
    _drawText(
      canvas,
      isHole ? 'BORE WALL' : 'BOSS WALL',
      Offset(wallTextX, wallTop + 10),
      TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: tokens.textMuted,
      ),
    );
    _drawText(
      canvas,
      toleranceLabel,
      Offset(wallTextX, wallTop + 23),
      IsoTypography.mono(tokens.textSecondary, fontSize: 9.5),
      maxWidth: wallW - 14,
    );

    // Endmill Cutter Body
    const cutterR = 24.0;
    final cutterCx = isHole ? padX + innerW * 0.59 : padX + innerW * 0.41;
    final cutterRect = Rect.fromLTWH(
      cutterCx - cutterR,
      wallTop + 4,
      cutterR * 2,
      wallH - 8,
    );
    final cutterRRect = RRect.fromRectAndRadius(
      cutterRect,
      const Radius.circular(5),
    );
    canvas.drawRRect(cutterRRect, Paint()..color = tokens.surfaceRecessed);
    canvas.drawRRect(
      cutterRRect,
      Paint()
        ..color = tokens.textSecondary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Subtle endmill flutes
    final flutePaint = Paint()
      ..color = tokens.borderHairline
      ..strokeWidth = 1.2;
    for (final yOff in const [20.0, 42.0, 64.0]) {
      canvas.drawLine(
        Offset(cutterRect.left + 4, cutterRect.top + yOff),
        Offset(cutterRect.right - 4, cutterRect.top + yOff - 10),
        flutePaint,
      );
    }

    // Cutter center axis (dashed)
    _drawDashedLine(
      canvas,
      Offset(cutterCx, wallTop - 2),
      Offset(cutterCx, wallTop + wallH + 4),
      Paint()
        ..color = tokens.textMuted.withValues(alpha: 0.7)
        ..strokeWidth = 1.0,
      dash: 4,
      gap: 3,
    );

    _drawText(
      canvas,
      'TOOL',
      Offset(cutterCx, cutterRect.center.dy - 5),
      IsoTypography.mono(
        tokens.textPrimary,
        fontSize: 9,
        fontWeight: FontWeight.w700,
      ),
      alignCenter: true,
    );

    // Directional ΔR Wear Shift Arrow + Callout Badge
    final int moveSign = switch (result.direction) {
      WearDirection.cutMore => isHole ? -1 : 1,
      WearDirection.cutLess => isHole ? 1 : -1,
      WearDirection.onTarget => 0,
    };

    if (moveSign != 0) {
      final arrowY = wallTop + wallH - 14;
      final start = Offset(cutterCx, arrowY);
      final end = Offset(cutterCx + moveSign * 40.0, arrowY);
      final arrowPaint = Paint()
        ..color = wearColor
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(start, end, arrowPaint);
      _drawArrowHead(canvas, end, moveSign > 0 ? 0 : math.pi, wearColor);
    }

    // Shift callout pill on open side
    final badgeW = math.min(92.0, innerW * 0.27);
    final badgeRect = isHole
        ? Rect.fromLTWH(w - padX - badgeW, wallTop + 14, badgeW, 36)
        : Rect.fromLTWH(padX, wallTop + 14, badgeW, 36);
    final badgeRRect = RRect.fromRectAndRadius(
      badgeRect,
      const Radius.circular(8),
    );
    canvas.drawRRect(badgeRRect, Paint()..color = tokens.surfaceRecessed);
    canvas.drawRRect(
      badgeRRect,
      Paint()
        ..color = wearColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    if (result.direction == WearDirection.onTarget) {
      _drawText(
        canvas,
        'ON TARGET',
        Offset(badgeRect.center.dx, badgeRect.center.dy - 6),
        IsoTypography.mono(
          wearColor,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
        ),
        alignCenter: true,
      );
    } else {
      _drawText(
        canvas,
        'G41/G42 SHIFT',
        Offset(badgeRect.center.dx, badgeRect.top + 6),
        TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w600,
          color: tokens.textMuted,
        ),
        alignCenter: true,
      );
      _drawText(
        canvas,
        '${formatSignedWearMicrons(result.radiusWearDeltaMm)} R',
        Offset(badgeRect.center.dx, badgeRect.top + 18),
        IsoTypography.mono(
          wearColor,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
        alignCenter: true,
      );
    }

    // -------------------------------------------------------------------------
    // DIVIDER
    // -------------------------------------------------------------------------
    const dividerY = 108.0;
    canvas.drawLine(
      Offset(padX, dividerY),
      Offset(w - padX, dividerY),
      Paint()
        ..color = tokens.borderHairline
        ..strokeWidth = 1.0,
    );

    // -------------------------------------------------------------------------
    // BOTTOM HALF: Proportional Tolerance Band (y: 116 .. 190)
    // -------------------------------------------------------------------------
    _drawText(
      canvas,
      result.hasPreFinishStock
          ? 'PREDICTED FINISH IN BAND'
          : 'PROBED POSITION IN BAND',
      const Offset(padX, 117),
      TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: tokens.textMuted,
      ),
    );
    _drawText(
      canvas,
      'IT ${(result.toleranceWidthMm * 1000).toStringAsFixed(1)} µm',
      Offset(w - padX, 117),
      IsoTypography.mono(tokens.textSecondary, fontSize: 9.5),
      alignRight: true,
    );

    final width = result.toleranceWidthMm;
    final pad = math.max(width * 0.45, 0.008);
    final plotted = result.predictedFinishDiameterMm;
    final viewMin = math.min(result.minLimitMm, plotted) - pad;
    final viewMax = math.max(result.maxLimitMm, plotted) + pad;
    final span = math.max(viewMax - viewMin, 1e-6);

    double xOf(double d) => padX + ((d - viewMin) / span) * innerW;

    const trackTop = 136.0;
    const trackH = 20.0;
    const trackCenterY = trackTop + trackH / 2;

    // Background ruler track
    final bgRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(padX, trackTop, innerW, trackH),
      const Radius.circular(6),
    );
    canvas.drawRRect(bgRect, Paint()..color = tokens.surfaceRecessed);
    canvas.drawRRect(
      bgRect,
      Paint()
        ..color = tokens.borderHairline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Tolerance zone band [minLimitMm, maxLimitMm]
    final minX = xOf(result.minLimitMm);
    final maxX = xOf(result.maxLimitMm);
    final bandW = math.max(maxX - minX, 4.0);
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(minX, trackTop, bandW, trackH),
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

    // Target aim vertical needle
    final aimX = xOf(result.targetDiameterMm);
    canvas.drawLine(
      Offset(aimX, trackTop - 5),
      Offset(aimX, trackTop + trackH + 5),
      Paint()
        ..color = tokens.accentHole
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Probed / Predicted finish dot + connecting error vector
    final measX = xOf(plotted).clamp(padX + 6.0, w - padX - 6.0);
    if ((measX - aimX).abs() > 2.5) {
      canvas.drawLine(
        Offset(measX, trackCenterY),
        Offset(aimX, trackCenterY),
        Paint()
          ..color = statusColor
          ..strokeWidth = 1.8,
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
        ..strokeWidth = 1.8,
    );

    // Scale labels
    _drawText(
      canvas,
      'Min ${result.minLimitMm.toStringAsFixed(3)}',
      const Offset(padX, 172),
      IsoTypography.mono(tokens.textMuted, fontSize: 10),
    );
    _drawText(
      canvas,
      'Aim ${result.targetDiameterMm.toStringAsFixed(4)}',
      Offset(w / 2, 172),
      IsoTypography.mono(
        tokens.accentHole,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
      alignCenter: true,
    );
    _drawText(
      canvas,
      'Max ${result.maxLimitMm.toStringAsFixed(3)}',
      Offset(w - padX, 172),
      IsoTypography.mono(tokens.textMuted, fontSize: 10),
      alignRight: true,
    );
  }

  void _drawDiagonalHatch(Canvas canvas, Rect rect, Color color) {
    canvas.save();
    canvas.clipRect(rect);
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    const step = 8.0;
    for (
      double x = rect.left - rect.height;
      x < rect.right + rect.height;
      x += step
    ) {
      canvas.drawLine(
        Offset(x, rect.bottom),
        Offset(x + rect.height, rect.top),
        paint,
      );
    }
    canvas.restore();
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dash,
    required double gap,
  }) {
    final total = (end - start).distance;
    if (total <= 0) return;
    final dir = (end - start) / total;
    double d = 0;
    while (d < total) {
      final segEnd = math.min(d + dash, total);
      canvas.drawLine(start + dir * d, start + dir * segEnd, paint);
      d += dash + gap;
    }
  }

  void _drawArrowHead(Canvas canvas, Offset tip, double angle, Color color) {
    const len = 7.0;
    const spread = 0.55;
    final p1 = Offset(
      tip.dx - len * math.cos(angle - spread),
      tip.dy - len * math.sin(angle - spread),
    );
    final p2 = Offset(
      tip.dx - len * math.cos(angle + spread),
      tip.dy - len * math.sin(angle + spread),
    );
    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset position,
    TextStyle style, {
    bool alignCenter = false,
    bool alignRight = false,
    double? maxWidth,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth ?? double.infinity);

    double dx = position.dx;
    if (alignCenter) {
      dx -= painter.width / 2;
    } else if (alignRight) {
      dx -= painter.width;
    }
    painter.paint(canvas, Offset(dx, position.dy));
  }

  @override
  bool shouldRepaint(covariant _WearDiagramPainter oldDelegate) {
    return oldDelegate.result.minLimitMm != result.minLimitMm ||
        oldDelegate.result.maxLimitMm != result.maxLimitMm ||
        oldDelegate.result.targetDiameterMm != result.targetDiameterMm ||
        oldDelegate.result.predictedFinishDiameterMm !=
            result.predictedFinishDiameterMm ||
        oldDelegate.result.featureType != result.featureType ||
        oldDelegate.result.hasPreFinishStock != result.hasPreFinishStock ||
        oldDelegate.toleranceLabel != toleranceLabel ||
        oldDelegate.showHatching != showHatching ||
        oldDelegate.tokens != tokens;
  }
}
