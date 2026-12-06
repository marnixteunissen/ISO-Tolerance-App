import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/iso286/iso286.dart';
import '../../state/calculator_providers.dart';
import '../theme/iso_theme_tokens.dart';

/// Responsive, proportional ISO 286 visual fit diagram rendered via [CustomPainter].
///
/// Displays the zero line, hole tolerance band, shaft tolerance band, optional
/// cross-section hatching, mean target dashes, and highlighted clearance gap /
/// interference / transition overlap zone.
class VisualFitDiagram extends StatelessWidget {
  const VisualFitDiagram({
    super.key,
    required this.fitResult,
    required this.showHatching,
    required this.onToggleHatching,
  });

  final FitResult? fitResult;
  final bool showHatching;
  final VoidCallback onToggleHatching;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final fit = fitResult;
    final combined = fit?.combinedFit;

    final String title;
    if (fit != null && fit.hole != null && fit.shaft == null) {
      title = 'Hole Profile (µm)';
    } else if (fit != null && fit.shaft != null && fit.hole == null) {
      title = 'Shaft Profile (µm)';
    } else {
      title = 'Hole vs. Shaft Profile (µm)';
    }

    return Container(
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
                    title,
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
                    if (combined != null)
                      Text(
                        formatFitRangeMicrons(combined),
                        style: IsoTypography.mono(
                          tokens.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (combined != null) const SizedBox(width: IsoSpacing.md),
                    InkWell(
                      key: const Key('hatch_toggle_btn'),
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
                ),
              ],
            ),
          ),
          SizedBox(
            height: 188,
            width: double.infinity,
            child: CustomPaint(
              key: const Key('visual_fit_diagram_canvas'),
              painter: VisualFitDiagramPainter(
                fitResult: fitResult,
                tokens: tokens,
                showHatching: showHatching,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Proportional [CustomPainter] for the ISO 286 hole/shaft tolerance bands.
class VisualFitDiagramPainter extends CustomPainter {
  const VisualFitDiagramPainter({
    required this.fitResult,
    required this.tokens,
    required this.showHatching,
  });

  final FitResult? fitResult;
  final IsoThemeTokens tokens;
  final bool showHatching;

  @override
  void paint(Canvas canvas, Size size) {
    final fit = fitResult;
    if (fit == null || (fit.hole == null && fit.shaft == null)) {
      _paintEmptyState(canvas, size);
      return;
    }

    const double plotTop = 28.0;
    final double plotBot = size.height - 26.0;
    final double plotH = plotBot - plotTop;

    final hole = fit.hole;
    final shaft = fit.shaft;
    final combined = fit.combinedFit;

    final minV = <double>[
      0.0,
      if (hole != null) hole.lowerDeviationMicrons,
      if (shaft != null) shaft.ei,
    ].reduce(math.min);

    final maxV = <double>[
      0.0,
      if (hole != null) hole.upperDeviationMicrons,
      if (shaft != null) shaft.es,
    ].reduce(math.max);

    final span = math.max(2.0, maxV - minV);
    final lo = minV - span * 0.28;
    final hi = maxV + span * 0.28;

    double yOf(double microns) =>
        plotBot - ((microns - lo) / (hi - lo)) * plotH;

    final y0 = yOf(0.0);

    // Zero line (dashed horizontal axis)
    _drawDashedLine(
      canvas,
      Offset(26, y0),
      Offset(size.width - 14, y0),
      Paint()
        ..color = tokens.axisStroke
        ..strokeWidth = 1.0,
      dashLength: 4,
      gapLength: 3,
    );
    _drawText(
      canvas,
      text: '0',
      style: IsoTypography.mono(
        tokens.textMuted,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
      anchor: Offset(22, y0),
      align: TextAlign.right,
      centerVertically: true,
    );

    final colW = (size.width * 0.24).clamp(64.0, 96.0);
    final sidePad = (size.width * 0.14).clamp(44.0, 68.0);
    final hasBoth = hole != null && shaft != null;

    final double holeX = hasBoth ? sidePad : (size.width - colW) / 2.0;
    final double shaftX = hasBoth
        ? size.width - sidePad - colW
        : (size.width - colW) / 2.0;

    final Color shaftColor;
    final Color shaftFill;
    if (combined != null) {
      switch (combined.fitType) {
        case FitType.interference:
          shaftColor = tokens.fitInterference;
          shaftFill = tokens.fitInterferenceFill;
        case FitType.transition:
          shaftColor = tokens.fitTransition;
          shaftFill = tokens.fitTransitionFill;
        case FitType.clearance:
          shaftColor = tokens.isDark ? tokens.fitClearance : tokens.textPrimary;
          shaftFill = tokens.fitClearanceFill;
      }
    } else {
      shaftColor = tokens.isDark ? tokens.fitClearance : tokens.textPrimary;
      shaftFill = tokens.fitClearanceFill;
    }

    double? hTop;
    double? hBot;
    if (hole != null) {
      hTop = yOf(hole.upperDeviationMicrons);
      hBot = yOf(hole.lowerDeviationMicrons);
      _paintHoleColumn(
        canvas: canvas,
        hole: hole,
        x: holeX,
        colW: colW,
        plotTop: plotTop,
        plotBot: plotBot,
        bandTop: hTop,
        bandBot: hBot,
      );
    }

    double? sTop;
    double? sBot;
    if (shaft != null) {
      sTop = yOf(shaft.es);
      sBot = yOf(shaft.ei);
      _paintShaftColumn(
        canvas: canvas,
        shaft: shaft,
        x: shaftX,
        colW: colW,
        plotTop: plotTop,
        plotBot: plotBot,
        bandTop: sTop,
        bandBot: sBot,
        strokeColor: shaftColor,
        fillColor: shaftFill,
      );
    }

    if (hasBoth &&
        combined != null &&
        hTop != null &&
        hBot != null &&
        sTop != null &&
        sBot != null) {
      _paintMatingZone(
        canvas: canvas,
        combined: combined,
        holeRight: holeX + colW,
        shaftLeft: shaftX,
        hTop: hTop,
        hBot: hBot,
        sTop: sTop,
        sBot: sBot,
      );
    }
  }

  void _paintHoleColumn({
    required Canvas canvas,
    required HoleLimits hole,
    required double x,
    required double colW,
    required double plotTop,
    required double plotBot,
    required double bandTop,
    required double bandBot,
  }) {
    _drawText(
      canvas,
      text: 'HOLE · ${hole.toleranceClass.designation}',
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: tokens.accentHole,
      ),
      anchor: Offset(x + colW / 2.0, 12),
      align: TextAlign.center,
      centerVertically: true,
    );

    if (showHatching && bandTop > plotTop + 2) {
      final bodyRect = Rect.fromLTRB(x, plotTop, x + colW, bandTop);
      _drawHatchedRect(canvas, bodyRect, anglePositive: true);
      final fadeH = math.min(18.0, bodyRect.height);
      final fadeRect = Rect.fromLTWH(x, plotTop, colW, fadeH);
      canvas.drawRect(
        fadeRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tokens.surfaceDiagram.withValues(alpha: 0.94),
              tokens.surfaceDiagram.withValues(alpha: 0.0),
            ],
          ).createShader(fadeRect),
      );
      final edgePaint = Paint()
        ..color = tokens.bodyStroke
        ..strokeWidth = 1.0;
      canvas.drawLine(Offset(x, plotTop), Offset(x, bandTop), edgePaint);
      canvas.drawLine(
        Offset(x + colW, plotTop),
        Offset(x + colW, bandTop),
        edgePaint,
      );
    }

    final bandHeight = math.max(4.0, bandBot - bandTop);
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, bandTop, colW, bandHeight),
      const Radius.circular(2),
    );
    canvas.drawRRect(bandRect, Paint()..color = tokens.accentHoleFill);
    canvas.drawRRect(
      bandRect,
      Paint()
        ..color = tokens.accentHole
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final meanY = bandTop + bandHeight / 2.0;
    _drawDashedLine(
      canvas,
      Offset(x + 6, meanY),
      Offset(x + colW - 6, meanY),
      Paint()
        ..color = tokens.accentMean
        ..strokeWidth = 1.2,
      dashLength: 2,
      gapLength: 2,
    );

    final topLabelY = bandBot - bandTop < 12 ? bandTop - 5 : bandTop;
    final botLabelY = bandBot - bandTop < 12 ? bandBot + 5 : bandBot;
    _drawText(
      canvas,
      text: formatMicronsSigned(hole.upperDeviationMicrons),
      style: IsoTypography.mono(
        tokens.accentHole,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
      anchor: Offset(x - 6, topLabelY),
      align: TextAlign.right,
      centerVertically: true,
    );
    _drawText(
      canvas,
      text: formatMicronsSigned(hole.lowerDeviationMicrons),
      style: IsoTypography.mono(tokens.textMuted, fontSize: 10),
      anchor: Offset(x - 6, botLabelY),
      align: TextAlign.right,
      centerVertically: true,
    );

    _drawText(
      canvas,
      text: 'IT ${formatMicronsUnsigned(hole.toleranceWidth)} µm',
      style: IsoTypography.mono(tokens.textMuted, fontSize: 9.5),
      anchor: Offset(x + colW / 2.0, plotBot + 14),
      align: TextAlign.center,
      centerVertically: true,
    );
  }

  void _paintShaftColumn({
    required Canvas canvas,
    required ShaftLimits shaft,
    required double x,
    required double colW,
    required double plotTop,
    required double plotBot,
    required double bandTop,
    required double bandBot,
    required Color strokeColor,
    required Color fillColor,
  }) {
    _drawText(
      canvas,
      text: 'SHAFT · ${shaft.toleranceClass.designation}',
      style: TextStyle(
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: strokeColor,
      ),
      anchor: Offset(x + colW / 2.0, 12),
      align: TextAlign.center,
      centerVertically: true,
    );

    if (showHatching && plotBot > bandBot + 2) {
      final bodyRect = Rect.fromLTRB(x, bandBot, x + colW, plotBot);
      _drawHatchedRect(canvas, bodyRect, anglePositive: false);
      final fadeH = math.min(18.0, bodyRect.height);
      final fadeTop = math.max(bandBot, plotBot - fadeH);
      final fadeRect = Rect.fromLTRB(x, fadeTop, x + colW, plotBot);
      canvas.drawRect(
        fadeRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              tokens.surfaceDiagram.withValues(alpha: 0.0),
              tokens.surfaceDiagram.withValues(alpha: 0.94),
            ],
          ).createShader(fadeRect),
      );
      final edgePaint = Paint()
        ..color = tokens.bodyStroke
        ..strokeWidth = 1.0;
      canvas.drawLine(Offset(x, bandBot), Offset(x, plotBot), edgePaint);
      canvas.drawLine(
        Offset(x + colW, bandBot),
        Offset(x + colW, plotBot),
        edgePaint,
      );
    }

    final bandHeight = math.max(4.0, bandBot - bandTop);
    final bandRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, bandTop, colW, bandHeight),
      const Radius.circular(2),
    );
    canvas.drawRRect(bandRect, Paint()..color = fillColor);
    canvas.drawRRect(
      bandRect,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final meanY = bandTop + bandHeight / 2.0;
    _drawDashedLine(
      canvas,
      Offset(x + 6, meanY),
      Offset(x + colW - 6, meanY),
      Paint()
        ..color = tokens.accentMean
        ..strokeWidth = 1.2,
      dashLength: 2,
      gapLength: 2,
    );

    final topLabelY = bandBot - bandTop < 12 ? bandTop - 5 : bandTop;
    final botLabelY = bandBot - bandTop < 12 ? bandBot + 5 : bandBot;
    _drawText(
      canvas,
      text: formatMicronsSigned(shaft.es),
      style: IsoTypography.mono(
        strokeColor,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
      anchor: Offset(x + colW + 6, topLabelY),
      align: TextAlign.left,
      centerVertically: true,
    );
    _drawText(
      canvas,
      text: formatMicronsSigned(shaft.ei),
      style: IsoTypography.mono(tokens.textMuted, fontSize: 10),
      anchor: Offset(x + colW + 6, botLabelY),
      align: TextAlign.left,
      centerVertically: true,
    );

    _drawText(
      canvas,
      text: 'IT ${formatMicronsUnsigned(shaft.toleranceWidth)} µm',
      style: IsoTypography.mono(tokens.textMuted, fontSize: 9.5),
      anchor: Offset(x + colW / 2.0, plotBot + 14),
      align: TextAlign.center,
      centerVertically: true,
    );
  }

  void _paintMatingZone({
    required Canvas canvas,
    required CombinedFit combined,
    required double holeRight,
    required double shaftLeft,
    required double hTop,
    required double hBot,
    required double sTop,
    required double sBot,
  }) {
    final midX = (holeRight + shaftLeft) / 2.0;

    switch (combined.fitType) {
      case FitType.clearance:
        final color = tokens.fitClearance;
        final guidePaint = Paint()
          ..color = color.withValues(alpha: 0.45)
          ..strokeWidth = 1.0;
        _drawDashedLine(
          canvas,
          Offset(holeRight, hBot),
          Offset(shaftLeft, hBot),
          guidePaint,
          dashLength: 2,
          gapLength: 2,
        );
        _drawDashedLine(
          canvas,
          Offset(holeRight, sTop),
          Offset(shaftLeft, sTop),
          guidePaint,
          dashLength: 2,
          gapLength: 2,
        );
        if ((sTop - hBot).abs() > 4) {
          canvas.drawLine(
            Offset(midX, hBot + 2),
            Offset(midX, sTop - 2),
            Paint()
              ..color = color
              ..strokeWidth = 1.5,
          );
        }
        canvas.drawCircle(Offset(midX, hBot), 2, Paint()..color = color);
        canvas.drawCircle(Offset(midX, sTop), 2, Paint()..color = color);

        final midY = (hBot + sTop) / 2.0;
        _drawBadge(
          canvas,
          center: Offset(midX, midY),
          text: '+${formatMicronsUnsigned(combined.minClearanceMicrons!)}',
          bgColor: tokens.surfaceDiagram,
          borderColor: color.withValues(alpha: 0.45),
          textColor: color,
        );

      case FitType.interference:
        final color = tokens.fitInterference;
        final guidePaint = Paint()
          ..color = color.withValues(alpha: 0.5)
          ..strokeWidth = 1.0;
        _drawDashedLine(
          canvas,
          Offset(holeRight, hTop),
          Offset(shaftLeft, hTop),
          guidePaint,
          dashLength: 2,
          gapLength: 2,
        );
        _drawDashedLine(
          canvas,
          Offset(holeRight, sBot),
          Offset(shaftLeft, sBot),
          guidePaint,
          dashLength: 2,
          gapLength: 2,
        );

        final midY = (hTop + sBot) / 2.0;
        _drawBadge(
          canvas,
          center: Offset(midX, midY),
          text: '−${formatMicronsUnsigned(combined.maxInterferenceMicrons!)}',
          bgColor: tokens.fitInterferenceBg,
          borderColor: color.withValues(alpha: 0.55),
          textColor: color,
        );

      case FitType.transition:
        final color = tokens.fitInterference;
        final ovTop = math.max(hTop, sTop);
        final ovBot = math.min(hBot, sBot);
        if (ovBot > ovTop) {
          final rect = Rect.fromLTRB(
            holeRight + 4,
            ovTop,
            shaftLeft - 4,
            ovBot,
          );
          if (rect.width > 8) {
            final rrect = RRect.fromRectAndRadius(
              rect,
              const Radius.circular(3),
            );
            canvas.drawRRect(
              rrect,
              Paint()..color = color.withValues(alpha: 0.14),
            );
            canvas.drawRRect(
              rrect,
              Paint()
                ..color = color.withValues(alpha: 0.45)
                ..style = PaintingStyle.stroke
                ..strokeWidth = 1.0,
            );
            _drawText(
              canvas,
              text: 'OVERLAP',
              style: IsoTypography.mono(
                color,
                fontSize: 9.0,
                fontWeight: FontWeight.w600,
              ),
              anchor: Offset(midX, (ovTop + ovBot) / 2.0),
              align: TextAlign.center,
              centerVertically: true,
            );
          }
        }
    }
  }

  void _paintEmptyState(Canvas canvas, Size size) {
    final y0 = size.height / 2.0;
    _drawDashedLine(
      canvas,
      Offset(24, y0),
      Offset(size.width - 24, y0),
      Paint()
        ..color = tokens.axisStroke
        ..strokeWidth = 1.0,
      dashLength: 4,
      gapLength: 3,
    );
    _drawText(
      canvas,
      text: 'Enter valid diameter (0 < D ≤ 500 mm)',
      style: IsoTypography.mono(tokens.textMuted, fontSize: 11),
      anchor: Offset(size.width / 2.0, y0 - 16),
      align: TextAlign.center,
      centerVertically: true,
    );
  }

  void _drawBadge(
    Canvas canvas, {
    required Offset center,
    required String text,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: IsoTypography.mono(
          textColor,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final badgeW = math.max(44.0, painter.width + 12.0);
    const badgeH = 18.0;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: badgeW, height: badgeH),
      const Radius.circular(4),
    );
    canvas.drawRRect(rrect, Paint()..color = bgColor);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    painter.paint(
      canvas,
      Offset(center.dx - painter.width / 2.0, center.dy - painter.height / 2.0),
    );
  }

  void _drawHatchedRect(
    Canvas canvas,
    Rect rect, {
    required bool anglePositive,
  }) {
    canvas.save();
    canvas.clipRect(rect);
    final paint = Paint()
      ..color = tokens.hatchStroke
      ..strokeWidth = 1.2;

    const step = 7.0;
    final diag = rect.width + rect.height;
    if (anglePositive) {
      for (double offset = -rect.height; offset < diag; offset += step) {
        canvas.drawLine(
          Offset(rect.left + offset, rect.top),
          Offset(rect.left + offset - rect.height, rect.bottom),
          paint,
        );
      }
    } else {
      for (double offset = -rect.height; offset < diag; offset += step) {
        canvas.drawLine(
          Offset(rect.left + offset, rect.top),
          Offset(rect.left + offset + rect.height, rect.bottom),
          paint,
        );
      }
    }
    canvas.restore();
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    required double dashLength,
    required double gapLength,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final total = math.sqrt(dx * dx + dy * dy);
    if (total <= 0) return;

    final ux = dx / total;
    final uy = dy / total;
    double dist = 0;
    while (dist < total) {
      final next = math.min(dist + dashLength, total);
      canvas.drawLine(
        Offset(start.dx + ux * dist, start.dy + uy * dist),
        Offset(start.dx + ux * next, start.dy + uy * next),
        paint,
      );
      dist += dashLength + gapLength;
    }
  }

  void _drawText(
    Canvas canvas, {
    required String text,
    required TextStyle style,
    required Offset anchor,
    required TextAlign align,
    bool centerVertically = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    final double x = switch (align) {
      TextAlign.center => anchor.dx - painter.width / 2.0,
      TextAlign.right || TextAlign.end => anchor.dx - painter.width,
      _ => anchor.dx,
    };
    final double y = centerVertically
        ? anchor.dy - painter.height / 2.0
        : anchor.dy;
    painter.paint(canvas, Offset(x, y));
  }

  @override
  bool shouldRepaint(covariant VisualFitDiagramPainter oldDelegate) =>
      oldDelegate.fitResult != fitResult ||
      oldDelegate.tokens != tokens ||
      oldDelegate.showHatching != showHatching;
}
