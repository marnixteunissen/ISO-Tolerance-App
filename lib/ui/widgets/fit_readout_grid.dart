import 'package:material_ui/material_ui.dart';

import '../../domain/iso286/iso286.dart';
import '../../state/calculator_providers.dart';
import '../theme/iso_theme_tokens.dart';

/// Two-column hairline readout displaying Hole and Shaft deviations, CAM mean targets,
/// and min/max dimensional limits.
class FitReadoutGrid extends StatelessWidget {
  const FitReadoutGrid({
    super.key,
    required this.fitResult,
    required this.holeClass,
    required this.shaftClass,
    required this.onTapHole,
    required this.onTapShaft,
  });

  final FitResult? fitResult;
  final HoleToleranceClass? holeClass;
  final ShaftToleranceClass? shaftClass;
  final VoidCallback onTapHole;
  final VoidCallback onTapShaft;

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
  });

  final String title;
  final Color titleColor;
  final String? deviationsText;
  final String? camTargetText;
  final String? limitsText;
  final bool isDisabled;
  final VoidCallback onTapDisabled;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;

    if (isDisabled) {
      return InkWell(
        onTap: onTapDisabled,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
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
          const SizedBox(height: 8),
          Text('CAM TARGET', style: IsoTypography.fieldLabel(tokens.textMuted)),
          const SizedBox(height: 4),
          Text(
            camTargetText ?? '—',
            style: IsoTypography.camValue(
              camTargetText != null ? tokens.textPrimary : tokens.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            limitsText ?? '—',
            style: IsoTypography.mono(tokens.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
