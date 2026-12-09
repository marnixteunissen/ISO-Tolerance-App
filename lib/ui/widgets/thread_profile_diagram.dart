import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/threads/threads.dart';
import '../../state/thread_providers.dart';
import '../theme/iso_theme_tokens.dart';

/// Full-bleed technical internal thread cross-section diagram matching
/// `design/mockups/08_unified_thread_standards.html` and `VisualFitDiagram`.
///
/// Renders hatched tapped-hole walls, 90° lead-in chamfer callout, 60°/55°
/// flank profile, parallel vs 1:16 tapered geometry, dashed pitch diameter
/// lines, pitch bracket, and a highlighted predrill core that visually widens
/// when switching between Cut Tap and Form / Roll Tap modes.
class ThreadProfileDiagram extends StatelessWidget {
  const ThreadProfileDiagram({
    super.key,
    required this.spec,
    required this.useFormTap,
    required this.showHatching,
    required this.onToggleHatching,
  });

  final ThreadSpec spec;
  final bool useFormTap;
  final bool showHatching;
  final VoidCallback onToggleHatching;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final activeForm = useFormTap && spec.formTapRange != null;
    final pitchSummary = spec.tpi != null
        ? 'P ${formatThreadMm(spec.pitchMm)} (${formatThreadMm(spec.tpi!)} TPI)'
        : 'P ${formatThreadMm(spec.pitchMm)} mm';

    return Container(
      key: const Key('thread_profile_diagram'),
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
                    'Internal Profile · ${activeForm ? 'Form / Roll Tap' : 'Cut Tap'}',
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
                      pitchSummary,
                      style: IsoTypography.mono(
                        tokens.textPrimary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: IsoSpacing.sm),
                    InkWell(
                      key: const Key('thread_hatch_toggle_btn'),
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
              painter: _ThreadProfilePainter(
                spec: spec,
                useFormTap: activeForm,
                showHatching: showHatching,
                tokens: tokens,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadProfilePainter extends CustomPainter {
  const _ThreadProfilePainter({
    required this.spec,
    required this.useFormTap,
    required this.showHatching,
    required this.tokens,
  });

  final ThreadSpec spec;
  final bool useFormTap;
  final bool showHatching;
  final IsoThemeTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final cx = w / 2;
    const padX = 12.0;
    const topY = 30.0;
    const botY = 164.0;
    const chamfH = 14.0;
    final majorHalf = math.min(68.0, w * 0.19);
    final coreHalf = useFormTap ? majorHalf * 0.81 : majorHalf * 0.66;
    final pitchHalf = majorHalf * spec.pitchDiameterMm / spec.majorDiameterMm;
    final taperShift = spec.isTapered ? 12.0 : 0.0;
    const toothCount = 5;
    const threadTop = topY + chamfH;
    const threadBot = botY - 8.0;
    const stepY = (threadBot - threadTop) / toothCount;

    final activeRange = (useFormTap && spec.formTapRange != null)
        ? spec.formTapRange!
        : spec.cutTapRange;

    // 1. Highlighted Predrill Core Band
    final corePath = Path()
      ..moveTo(cx - coreHalf, threadTop)
      ..lineTo(cx + coreHalf, threadTop)
      ..lineTo(cx + (coreHalf - taperShift), botY)
      ..lineTo(cx - (coreHalf - taperShift), botY)
      ..close();
    canvas.drawPath(corePath, Paint()..color = tokens.accentHoleFill);

    // 2. Hatched Left & Right Thread Walls
    Path buildWall(double side) {
      final outerX = side < 0 ? padX : w - padX;
      final mouthX = cx + side * (majorHalf + 10);
      final startMajorX = cx + side * majorHalf;
      final p = Path()
        ..moveTo(outerX, topY)
        ..lineTo(mouthX, topY)
        ..lineTo(startMajorX, threadTop);
      for (int i = 0; i < toothCount; i++) {
        final y0 = threadTop + i * stepY;
        final yMid = y0 + stepY * 0.5;
        final y1 = y0 + stepY;
        final fracMid = (i + 0.5) / toothCount;
        final frac1 = (i + 1.0) / toothCount;
        final xCrest = cx + side * (coreHalf - taperShift * fracMid);
        final xRoot = cx + side * (majorHalf - taperShift * frac1);
        p
          ..lineTo(xCrest, yMid)
          ..lineTo(xRoot, y1);
      }
      p
        ..lineTo(cx + side * (majorHalf - taperShift), botY)
        ..lineTo(outerX, botY)
        ..close();
      return p;
    }

    final leftWall = buildWall(-1);
    final rightWall = buildWall(1);
    final wallBg = Paint()..color = tokens.surfaceRecessed;
    final wallStroke = Paint()
      ..color = tokens.bodyStroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeJoin = StrokeJoin.round;

    for (final wall in [leftWall, rightWall]) {
      canvas.drawPath(wall, wallBg);
      if (showHatching) {
        canvas.save();
        canvas.clipPath(wall);
        _drawDiagonalHatch(
          canvas,
          Rect.fromLTWH(padX, topY, w - padX * 2, botY - topY),
          tokens.hatchStroke,
        );
        canvas.restore();
      }
      canvas.drawPath(wall, wallStroke);
    }

    // 3. Center Axis
    _drawDashedLine(
      canvas,
      Offset(cx, 16),
      Offset(cx, 174),
      Paint()
        ..color = tokens.textMuted.withValues(alpha: 0.6)
        ..strokeWidth = 1.0,
      dash: 5,
      gap: 3,
    );

    // 4. Dashed Pitch Diameter (D2) Lines
    final pitchPaint = Paint()
      ..color = tokens.textSecondary.withValues(alpha: 0.7)
      ..strokeWidth = 1.0;
    _drawDashedLine(
      canvas,
      Offset(cx - pitchHalf, threadTop),
      Offset(cx - (pitchHalf - taperShift), botY),
      pitchPaint,
      dash: 3,
      gap: 3,
    );
    _drawDashedLine(
      canvas,
      Offset(cx + pitchHalf, threadTop),
      Offset(cx + (pitchHalf - taperShift), botY),
      pitchPaint,
      dash: 3,
      gap: 3,
    );

    // 5. Top 90° Chamfer Callout
    final chamfLeft = cx - (majorHalf + 10);
    final chamfRight = cx + (majorHalf + 10);
    canvas.drawLine(
      Offset(chamfLeft, 18),
      Offset(chamfRight, 18),
      Paint()
        ..color = tokens.textSecondary
        ..strokeWidth = 1.1,
    );
    _drawArrowHead(
      canvas,
      Offset(chamfLeft, 18),
      math.pi,
      tokens.textSecondary,
    );
    _drawArrowHead(canvas, Offset(chamfRight, 18), 0, tokens.textSecondary);

    final chamfLabel = '90° Ø${formatThreadMm(spec.chamferDiameterMm)}';
    final chamfPill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, 16), width: 84, height: 15),
      const Radius.circular(4),
    );
    canvas.drawRRect(chamfPill, Paint()..color = tokens.surfaceDiagram);
    _drawText(
      canvas,
      chamfLabel,
      Offset(cx, 10),
      IsoTypography.mono(
        tokens.textSecondary,
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
      ),
      alignCenter: true,
    );

    // 6. Hero Predrill Core Dimension Arrow & Pill
    const coreArrowY = 104.0;
    final coreLeft = cx - coreHalf + 3;
    final coreRight = cx + coreHalf - 3;
    canvas.drawLine(
      Offset(coreLeft, coreArrowY),
      Offset(coreRight, coreArrowY),
      Paint()
        ..color = tokens.accentHole
        ..strokeWidth = 1.6,
    );
    _drawArrowHead(
      canvas,
      Offset(coreLeft, coreArrowY),
      math.pi,
      tokens.accentHole,
    );
    _drawArrowHead(canvas, Offset(coreRight, coreArrowY), 0, tokens.accentHole);

    final corePill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, 91), width: 74, height: 19),
      const Radius.circular(6),
    );
    canvas.drawRRect(corePill, Paint()..color = tokens.surfaceDiagram);
    canvas.drawRRect(
      corePill,
      Paint()
        ..color = tokens.accentHole
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    _drawText(
      canvas,
      'Ø${formatThreadMm(activeRange.recommendedMm)}',
      Offset(cx, 84.5),
      IsoTypography.mono(
        tokens.accentHole,
        fontSize: 10.5,
        fontWeight: FontWeight.w700,
      ),
      alignCenter: true,
    );
    _drawText(
      canvas,
      useFormTap ? 'FORM CORE' : 'CUT PREDRILL',
      Offset(cx, 109),
      TextStyle(
        fontSize: 8.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
        color: tokens.accentHole,
      ),
      alignCenter: true,
    );

    // 7. Bottom Major Diameter Label
    _drawText(
      canvas,
      'Major d = ${formatThreadMm(spec.majorDiameterMm)} mm',
      Offset(cx, 172),
      IsoTypography.mono(tokens.textSecondary, fontSize: 9.5),
      alignCenter: true,
    );

    // 8. Left Wall Annotation: Flank Angle / Taper
    _drawText(
      canvas,
      '${spec.flankAngleDeg}°',
      Offset(padX + 8, 44),
      IsoTypography.mono(
        tokens.textPrimary,
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    );
    _drawText(
      canvas,
      spec.isTapered ? 'Taper ${spec.taperRatio}' : 'Parallel',
      Offset(padX + 8, 57),
      TextStyle(fontSize: 8.5, color: tokens.textMuted),
    );

    // 9. Right Wall Annotation: Pitch Bracket
    final pY1 = threadTop + stepY * 1.5;
    final pY2 = threadTop + stepY * 2.5;
    final bracketX = cx + majorHalf + 18;
    final brPaint = Paint()
      ..color = tokens.textMuted
      ..strokeWidth = 1.0;
    canvas.drawLine(
      Offset(bracketX - 10, pY1),
      Offset(bracketX + 4, pY1),
      brPaint,
    );
    canvas.drawLine(
      Offset(bracketX - 10, pY2),
      Offset(bracketX + 4, pY2),
      brPaint,
    );
    canvas.drawLine(
      Offset(bracketX, pY1),
      Offset(bracketX, pY2),
      Paint()
        ..color = tokens.textSecondary
        ..strokeWidth = 1.2,
    );
    _drawText(
      canvas,
      'P ${formatThreadMm(spec.pitchMm)}',
      Offset(bracketX + 7, (pY1 + pY2) / 2 - 5.5),
      IsoTypography.mono(
        tokens.textPrimary,
        fontSize: 9.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  void _drawDiagonalHatch(Canvas canvas, Rect rect, Color color) {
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
    const len = 5.5;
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
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final dx = alignCenter ? position.dx - painter.width / 2 : position.dx;
    painter.paint(canvas, Offset(dx, position.dy));
  }

  @override
  bool shouldRepaint(covariant _ThreadProfilePainter oldDelegate) {
    return oldDelegate.spec.designation != spec.designation ||
        oldDelegate.useFormTap != useFormTap ||
        oldDelegate.showHatching != showHatching ||
        oldDelegate.tokens != tokens;
  }
}
