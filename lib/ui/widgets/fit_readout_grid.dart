import 'package:material_ui/material_ui.dart';

import '../../domain/iso286/iso286.dart';
import '../../state/calculator_providers.dart';
import '../theme/iso_theme_tokens.dart';

/// Two-column hairline readout displaying Hole and Shaft deviations, CAM mean targets,
/// min/max dimensional limits, and optional 1-tap `Wear ↗` handoff triggers.
class FitReadoutGrid extends StatelessWidget {
  const FitReadoutGrid({
    super.key,
    required this.fitResult,
    required this.holeClass,
    required this.shaftClass,
    required this.onTapHole,
    required this.onTapShaft,
    this.onOpenWearHole,
    this.onOpenWearShaft,
  });

  final FitResult? fitResult;
  final HoleToleranceClass? holeClass;
  final ShaftToleranceClass? shaftClass;
  final VoidCallback onTapHole;
  final VoidCallback onTapShaft;
  final VoidCallback? onOpenWearHole;
  final VoidCallback? onOpenWearShaft;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final hole = fitResult?.hole;
    final shaft = fitResult?.shaft;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _ReadoutColumn(
              title: hole != null
                  ? 'Hole ${hole.toleranceClass.designation}'
                  : (holeClass != null
                        ? 'Hole ${holeClass!.designation}'
                        : 'Hole'),
              titleColor: tokens.accentHole,
              deviationsText: hole != null
                  ? '${formatMicronsSigned(hole.upperDeviationMicrons)} / '
                        '${formatMicronsSigned(hole.lowerDeviationMicrons)}'
                  : null,
              camTargetText: hole != null
                  ? formatMm(hole.meanTarget, decimals: 4)
                  : null,
              limitsText: hole != null
                  ? '${formatMm(hole.minLimit)} – ${formatMm(hole.maxLimit)}'
                  : null,
              isDisabled: holeClass == null,
              onTapDisabled: onTapHole,
              wearButtonKey: const Key('fits_to_wear_hole_btn'),
              onTapWear: hole != null ? onOpenWearHole : null,
            ),
          ),
          Container(width: 1, color: tokens.borderHairline),
          Expanded(
            child: _ReadoutColumn(
              title: shaft != null
                  ? 'Shaft ${shaft.toleranceClass.designation}'
                  : (shaftClass != null
                        ? 'Shaft ${shaftClass!.designation}'
                        : 'Shaft'),
              titleColor: tokens.textPrimary,
              deviationsText: shaft != null
                  ? '${formatMicronsSigned(shaft.es)} / '
                        '${formatMicronsSigned(shaft.ei)}'
                  : null,
              camTargetText: shaft != null
                  ? formatMm(shaft.meanTarget, decimals: 4)
                  : null,
              limitsText: shaft != null
                  ? '${formatMm(shaft.minLimit)} – ${formatMm(shaft.maxLimit)}'
                  : null,
              isDisabled: shaftClass == null,
              onTapDisabled: onTapShaft,
              wearButtonKey: const Key('fits_to_wear_shaft_btn'),
              onTapWear: shaft != null ? onOpenWearShaft : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadoutColumn extends StatelessWidget {
  const _ReadoutColumn({
    required this.title,
    required this.titleColor,
    required this.deviationsText,
    required this.camTargetText,
    required this.limitsText,
    required this.isDisabled,
    required this.onTapDisabled,
    required this.wearButtonKey,
    this.onTapWear,
  });

  final String title;
  final Color titleColor;
  final String? deviationsText;
  final String? camTargetText;
  final String? limitsText;
  final bool isDisabled;
  final VoidCallback onTapDisabled;
  final Key wearButtonKey;
  final VoidCallback? onTapWear;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;

    if (isDisabled) {
      return InkWell(
        onTap: onTapDisabled,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
              const SizedBox(height: IsoSpacing.xs),
              Text(
                'Not selected',
                style: TextStyle(fontSize: 12, color: tokens.textMuted),
              ),
              const SizedBox(height: 2),
              Text(
                'Tap to add class',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: tokens.accentIndicator,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: titleColor,
                  ),
                ),
              ),
              if (deviationsText != null) ...[
                const SizedBox(width: 4),
                Text(
                  deviationsText!,
                  style: IsoTypography.mono(tokens.textMuted, fontSize: 11),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text('CAM TARGET', style: IsoTypography.fieldLabel(tokens.textMuted)),
          const SizedBox(height: 3),
          Text(
            camTargetText ?? '—',
            style: IsoTypography.camValue(
              camTargetText != null ? tokens.textPrimary : tokens.textMuted,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            limitsText ?? '—',
            style: IsoTypography.mono(tokens.textSecondary, fontSize: 12),
          ),
          if (onTapWear != null) ...[
            const SizedBox(height: 8),
            InkWell(
              key: wearButtonKey,
              borderRadius: BorderRadius.circular(6),
              onTap: onTapWear,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.surfaceRecessed,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: tokens.borderHairline),
                ),
                child: Text(
                  'Wear ↗',
                  style: IsoTypography.mono(
                    tokens.accentHole,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
