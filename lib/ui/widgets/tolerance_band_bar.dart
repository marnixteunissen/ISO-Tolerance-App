import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/wear/wear.dart';
import '../../state/wear_providers.dart';
import '../theme/iso_theme_tokens.dart';

/// Full-bleed technical CNC cutter-wall & tolerance band diagram matching
/// `design/mockups/10_wear_v2_workflow.html`.
///
/// Top half shows G41/G42 cutter-to-wall geometry (internal bore vs external
/// boss, optional pre-finish stock layer, and directional `ΔR` shift).
/// Bottom half plots a **locked-scale** tolerance band around `[min, max]`
/// with aligned `Min / Target / Max` labels and off-scale edge badges when
/// `Expected Finish` falls outside the visible window.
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

    final headerRight = result.hasPreFinishStock
        ? 'Exp Ø${result.predictedFinishDiameterMm.toStringAsFixed(4)}'
        : 'Err ${formatSignedWearMicrons(result.diameterErrorMm)}';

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
        IsoSpacing.md,
        IsoSpacing.xl,
        IsoSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Band Position & Expected Finish',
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
                      headerRight,
                      style: IsoTypography.mono(
                        tokens.textPrimary,
                        fontSize: 11,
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
            height: 176,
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
    final isScrap = result.status == MeasurementStatus.outOfSpec;

    // -------------------------------------------------------------------------
    // TOP HALF: Compact G41/G42 Cutter-to-Wall Cutaway (y: 4 .. 68)
    // -------------------------------------------------------------------------
    const wallTop = 6.0;
    const wallH = 58.0;
    final wallW = innerW * 0.29;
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

    // Optional pre-finish stock strip
    const stockW = 14.0;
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
        result.programmedRadialStockMm.toStringAsFixed(2),
        Offset.zero,
        IsoTypography.mono(
          tokens.accentHole,
          fontSize: 8,
          fontWeight: FontWeight.w600,
        ),
        alignCenter: true,
      );
      canvas.restore();
    }

    _drawText(
      canvas,
      isHole ? 'BORE WALL' : 'BOSS WALL',
      Offset(wallRect.left + 7, wallTop + 8),
      TextStyle(
        fontSize: 8.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: tokens.textMuted,
      ),
    );
    _drawText(
      canvas,
      'Ø${result.measuredDiameterMm.toStringAsFixed(3)}',
      Offset(wallRect.left + 7, wallTop + 21),
      IsoTypography.mono(tokens.textSecondary, fontSize: 9.5),
      maxWidth: wallW - 12,
    );

    // Endmill Tool centered
    const cutterR = 20.0;
    final cutterCx = w / 2;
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
    _drawDashedLine(
      canvas,
      Offset(cutterCx, wallTop - 2),
      Offset(cutterCx, wallTop + wallH + 2),
      Paint()
        ..color = tokens.textMuted.withValues(alpha: 0.6)
        ..strokeWidth = 1.0,
      dash: 3,
      gap: 3,
    );
    _drawText(
      canvas,
      'TOOL',
      Offset(cutterCx, cutterRect.center.dy - 6),
      IsoTypography.mono(
        tokens.textPrimary,
        fontSize: 8.5,
        fontWeight: FontWeight.w700,
      ),
      alignCenter: true,
    );

    // Directional ΔR shift arrow
    final int moveSign = switch (result.direction) {
      WearDirection.cutMore => isHole ? -1 : 1,
      WearDirection.cutLess => isHole ? 1 : -1,
      WearDirection.onTarget => 0,
    };
    if (moveSign != 0) {
      final arrowY = wallTop + wallH - 11;
      final start = Offset(cutterCx, arrowY);
      final end = Offset(cutterCx + moveSign * 34.0, arrowY);
      canvas.drawLine(
        start,
        end,
        Paint()
          ..color = wearColor
          ..strokeWidth = 2.1
          ..strokeCap = StrokeCap.round,
      );
      _drawArrowHead(canvas, end, moveSign > 0 ? 0 : math.pi, wearColor);
    }

    // Open-side shift callout pill
    final badgeW = math.min(94.0, innerW * 0.29);
    final badgeRect = isHole
        ? Rect.fromLTWH(w - padX - badgeW, wallTop + 8, badgeW, 42)
        : Rect.fromLTWH(padX, wallTop + 8, badgeW, 42);
    final badgeRRect = RRect.fromRectAndRadius(
      badgeRect,
      const Radius.circular(8),
    );
    final badgeBorderColor = isScrap ? tokens.fitInterference : wearColor;
    canvas.drawRRect(badgeRRect, Paint()..color = tokens.surfaceRecessed);
    canvas.drawRRect(
      badgeRRect,
      Paint()
        ..color = badgeBorderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    _drawText(
      canvas,
      isScrap ? 'NEXT PART' : 'SHIFT TOOL',
      Offset(badgeRect.center.dx, badgeRect.top + 6),
      TextStyle(
        fontSize: 8,
        fontWeight: FontWeight.w600,
        color: isScrap ? tokens.fitInterference : tokens.textMuted,
      ),
      alignCenter: true,
    );
    _drawText(
      canvas,
      result.direction == WearDirection.onTarget
          ? '0.0 µm'
          : '${formatSignedWearMicrons(result.radiusWearDeltaMm)} R',
      Offset(badgeRect.center.dx, badgeRect.top + 20),
      IsoTypography.mono(
        badgeBorderColor,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
      alignCenter: true,
    );

    // -------------------------------------------------------------------------
    // DIVIDER
    // -------------------------------------------------------------------------
    const dividerY = 76.0;
    canvas.drawLine(
      Offset(padX, dividerY),
      Offset(w - padX, dividerY),
      Paint()
        ..color = tokens.borderHairline
        ..strokeWidth = 1.0,
    );

    // -------------------------------------------------------------------------
    // BOTTOM HALF: Locked-Scale Tolerance Band (y: 84 .. 172)
    // -------------------------------------------------------------------------
    _drawText(
      canvas,
      result.hasPreFinishStock
          ? 'EXPECTED FINISH VS TARGET'
          : 'MEASURED VS TARGET',
      const Offset(padX, 84),
      TextStyle(
        fontSize: 8.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: tokens.textMuted,
      ),
    );
    _drawText(
      canvas,
      'Band ${(result.toleranceWidthMm * 1000).toStringAsFixed(0)} µm',
      Offset(w - padX, 84),
      IsoTypography.mono(tokens.textSecondary, fontSize: 9.5),
      alignRight: true,
    );

    // Locked scale around [min, max] so band always occupies stable center ~35%
    final width = math.max(result.toleranceWidthMm, 0.004);
    final sidePad = math.max(width * 0.95, 0.008);
    final viewMin = result.minLimitMm - sidePad;
    final viewMax = result.maxLimitMm + sidePad;
    final span = math.max(viewMax - viewMin, 1e-6);

    double xOf(double d) => padX + ((d - viewMin) / span) * innerW;

    const trackTop = 104.0;
    const trackH = 22.0;
    const trackCenterY = trackTop + trackH / 2;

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

    // Tolerance band [Min, Max]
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

    // Target aim needle
    final aimX = xOf(result.targetDiameterMm);
    canvas.drawLine(
      Offset(aimX, trackTop - 5),
      Offset(aimX, trackTop + trackH + 5),
      Paint()
        ..color = tokens.accentHole
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );

    // Expected Finish dot with off-scale clamping + badge
    final plotted = result.predictedFinishDiameterMm;
    final rawExpX = xOf(plotted);
    final offLeft = rawExpX < padX + 6;
    final offRight = rawExpX > w - padX - 6;
    final expX = rawExpX.clamp(padX + 6.0, w - padX - 6.0);

    if ((expX - aimX).abs() > 2.5) {
      canvas.drawLine(
        Offset(expX, trackCenterY),
        Offset(aimX, trackCenterY),
        Paint()
          ..color = statusColor
          ..strokeWidth = 1.8,
      );
    }
    canvas.drawCircle(
      Offset(expX, trackCenterY),
      5.5,
      Paint()..color = statusColor,
    );
    canvas.drawCircle(
      Offset(expX, trackCenterY),
      5.5,
      Paint()
        ..color = tokens.surfaceDiagram
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    if (offLeft || offRight) {
      final deltaUm = ((plotted - result.targetDiameterMm) * 1000).round();
      final badgeTxt = offLeft ? '◀ $deltaUm µm' : '+$deltaUm µm ▶';
      _drawText(
        canvas,
        badgeTxt,
        Offset(offLeft ? padX + 16 : w - padX - 16, trackTop + 5),
        IsoTypography.mono(
          statusColor,
          fontSize: 9,
          fontWeight: FontWeight.w700,
        ),
        alignRight: offRight,
      );
    }

    // Aligned Min / Target / Max labels
    _drawText(
      canvas,
      'Min ${result.minLimitMm.toStringAsFixed(3)}',
      Offset(padX, 134),
      IsoTypography.mono(tokens.textMuted, fontSize: 9.5),
    );
    _drawText(
      canvas,
      'Target ${result.targetDiameterMm.toStringAsFixed(4)}',
      Offset(aimX.clamp(padX + 76, w - padX - 76), 134),
      IsoTypography.mono(
        tokens.accentHole,
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
      ),
      alignCenter: true,
    );
    _drawText(
      canvas,
      'Max ${result.maxLimitMm.toStringAsFixed(3)}',
      Offset(w - padX, 134),
      IsoTypography.mono(tokens.textMuted, fontSize: 9.5),
      alignRight: true,
    );

    // Compact legend line
    canvas.drawCircle(
      const Offset(padX + 4, 158),
      3.2,
      Paint()..color = statusColor,
    );
    _drawText(
      canvas,
      '${result.hasPreFinishStock ? 'Expected Finish' : 'Measured'} Ø${plotted.toStringAsFixed(4)}',
      const Offset(padX + 12, 152),
      TextStyle(fontSize: 9.5, color: tokens.textSecondary),
    );
    _drawText(
      canvas,
      result.hasPreFinishStock
          ? 'Stock ${result.programmedRadialStockMm.toStringAsFixed(2)}/side'
          : 'Finish pass',
      Offset(w - padX, 152),
      IsoTypography.mono(tokens.textMuted, fontSize: 9),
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
    const len = 6.5;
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
        oldDelegate.result.status != result.status ||
        oldDelegate.toleranceLabel != toleranceLabel ||
        oldDelegate.showHatching != showHatching ||
        oldDelegate.tokens != tokens;
  }
}
