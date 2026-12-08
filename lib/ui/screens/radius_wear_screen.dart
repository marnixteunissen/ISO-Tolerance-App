import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/wear/wear.dart';
import '../../state/calculator_providers.dart';
import '../../state/wear_providers.dart';
import '../theme/iso_theme_tokens.dart';
import '../widgets/tolerance_band_bar.dart';

/// CNC milling radius wear (`G41`/`G42`) compensation calculator screen.
class RadiusWearScreen extends ConsumerStatefulWidget {
  const RadiusWearScreen({super.key});

  @override
  ConsumerState<RadiusWearScreen> createState() => _RadiusWearScreenState();
}

class _RadiusWearScreenState extends ConsumerState<RadiusWearScreen> {
  late final TextEditingController _measuredController;
  late final TextEditingController _currentWearController;
  late final TextEditingController _progNominalController;
  late final TextEditingController _progStockController;
  late final TextEditingController _customNominalController;
  late final TextEditingController _customUpperController;
  late final TextEditingController _customLowerController;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(wearInputProvider);
    _measuredController = TextEditingController(text: initial.measuredText);
    _currentWearController = TextEditingController(
      text: initial.currentWearText,
    );
    _progNominalController = TextEditingController(
      text: initial.programmedNominalText,
    );
    _progStockController = TextEditingController(
      text: initial.programmedStockText,
    );
    _customNominalController = TextEditingController(
      text: initial.customNominalText,
    );
    _customUpperController = TextEditingController(
      text: initial.customUpperDevText,
    );
    _customLowerController = TextEditingController(
      text: initial.customLowerDevText,
    );
  }

  @override
  void dispose() {
    _measuredController.dispose();
    _currentWearController.dispose();
    _progNominalController.dispose();
    _progStockController.dispose();
    _customNominalController.dispose();
    _customUpperController.dispose();
    _customLowerController.dispose();
    super.dispose();
  }

  Future<void> _copySummary(WearResult result, String label) async {
    final summary = RadiusWearCalculator.formatSummary(
      result,
      toleranceLabel: label,
    );
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Copied: $summary'),
        duration: const Duration(milliseconds: 2500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final computed = ref.watch(wearComputedProvider);
    final inputs = computed.inputs;
    final notifier = ref.read(wearInputProvider.notifier);
    final themeMode = ref.watch(calculatorProvider.select((s) => s.themeMode));
    final toggleTheme = ref.read(calculatorProvider.notifier).toggleTheme;
    final tokens = context.isoTokens;
    final result = computed.validResult;

    return Scaffold(
      backgroundColor: tokens.surfaceCanvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: IsoSpacing.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _WearHeader(
                    result: result,
                    themeMode: themeMode,
                    onToggleTheme: toggleTheme,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: IsoSpacing.xxl,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Feature Type (Hole / Boss) & Tolerance Source (ISO 286 / Custom)
                        Row(
                          children: [
                            Expanded(
                              child: _SegmentedPair<FeatureType>(
                                leftKey: const Key('wear_feature_hole'),
                                rightKey: const Key('wear_feature_boss'),
                                leftValue: FeatureType.hole,
                                rightValue: FeatureType.boss,
                                leftLabel: 'Hole',
                                rightLabel: 'Boss',
                                selected: inputs.featureType,
                                onChanged: notifier.setFeatureType,
                              ),
                            ),
                            const SizedBox(width: IsoSpacing.sm),
                            Expanded(
                              child: _SegmentedPair<ToleranceSource>(
                                leftKey: const Key('wear_source_iso'),
                                rightKey: const Key('wear_source_custom'),
                                leftValue: ToleranceSource.iso286,
                                rightValue: ToleranceSource.custom,
                                leftLabel: 'ISO 286',
                                rightLabel: 'Custom',
                                selected: inputs.source,
                                onChanged: notifier.setSource,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: IsoSpacing.md),

                        // Tolerance limits card (synced ISO 286 or Custom inputs)
                        if (inputs.source == ToleranceSource.iso286)
                          _SyncedToleranceCard(
                            label: computed.toleranceLabel,
                            minLimitMm: computed.minLimitMm,
                            maxLimitMm: computed.maxLimitMm,
                          )
                        else
                          _CustomToleranceCard(
                            nominalController: _customNominalController,
                            upperController: _customUpperController,
                            lowerController: _customLowerController,
                            onNominalChanged: notifier.setCustomNominalText,
                            onUpperChanged: notifier.setCustomUpperDevText,
                            onLowerChanged: notifier.setCustomLowerDevText,
                          ),

                        const SizedBox(height: IsoSpacing.md),

                        // Probed measurement & optional current tool wear
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _NumericInputBox(
                                fieldKey: const Key('wear_measured_input'),
                                label: 'PROBED Ø',
                                unit: 'mm',
                                controller: _measuredController,
                                onChanged: notifier.setMeasuredText,
                              ),
                            ),
                            const SizedBox(width: IsoSpacing.sm),
                            Expanded(
                              flex: 2,
                              child: _NumericInputBox(
                                fieldKey: const Key('wear_current_input'),
                                label: 'CURRENT R',
                                unit: 'mm (opt)',
                                hintText: '0.000',
                                controller: _currentWearController,
                                onChanged: notifier.setCurrentWearText,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: IsoSpacing.sm),

                        // Optional CAM Programmed Nominal Ø & Pre-Finish Radial Stock
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: _NumericInputBox(
                                fieldKey: const Key('wear_prog_nominal_input'),
                                label: 'PROG NOMINAL Ø',
                                unit: 'mm (opt)',
                                hintText: computed.minLimitMm != null
                                    ? formatNominal(
                                        computed.minLimitMm!.floorToDouble(),
                                      )
                                    : '25',
                                controller: _progNominalController,
                                onChanged: notifier.setProgrammedNominalText,
                              ),
                            ),
                            const SizedBox(width: IsoSpacing.sm),
                            Expanded(
                              flex: 2,
                              child: _NumericInputBox(
                                fieldKey: const Key('wear_prog_stock_input'),
                                label: 'STOCK / SIDE',
                                unit: 'mm (opt)',
                                hintText: '0.000',
                                controller: _progStockController,
                                onChanged: notifier.setProgrammedStockText,
                                trailingAction:
                                    inputs.programmedStockText.trim().isNotEmpty
                                    ? InkWell(
                                        key: const Key('wear_clear_stock_btn'),
                                        onTap: () {
                                          _progStockController.clear();
                                          notifier.setProgrammedStockText('');
                                        },
                                        child: Text(
                                          '0',
                                          style: IsoTypography.mono(
                                            tokens.accentHole,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: IsoSpacing.md),

                        // Aim target position in tolerance band
                        _AimPointCard(
                          aimPercent: inputs.aimPercent,
                          targetDiameterMm: result?.targetDiameterMm,
                          onChanged: notifier.setAimPercent,
                        ),

                        if (computed.errorMessage != null) ...[
                          const SizedBox(height: IsoSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              computed.errorMessage!,
                              key: const Key('wear_validation_error'),
                              style: TextStyle(
                                fontSize: 12,
                                color: tokens.fitInterference,
                              ),
                            ),
                          ),
                        ],

                        if (result != null) ...[
                          const SizedBox(height: IsoSpacing.md),
                          ToleranceBandBar(result: result),
                          const SizedBox(height: IsoSpacing.md),
                          _WearReadoutCard(result: result),
                          const SizedBox(height: IsoSpacing.lg),
                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              key: const Key('copy_wear_btn'),
                              onPressed: () =>
                                  _copySummary(result, computed.toleranceLabel),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: tokens.btnPrimaryBg,
                                foregroundColor: tokens.btnPrimaryFg,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    IsoRadii.button,
                                  ),
                                ),
                              ),
                              child: Text(
                                'Copy Wear Summary',
                                style: IsoTypography.buttonLabel(
                                  tokens.btnPrimaryFg,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WearHeader extends StatelessWidget {
  const _WearHeader({
    required this.result,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final WearResult? result;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;

    final String badgeText;
    final Color badgeBg;
    final Color badgeFg;
    if (result == null) {
      badgeText = 'Check Input';
      badgeBg = tokens.fitInterferenceBg;
      badgeFg = tokens.fitInterference;
    } else {
      switch (result!.status) {
        case MeasurementStatus.inTolerance:
          badgeText = 'In Tolerance';
          badgeBg = tokens.fitClearanceBg;
          badgeFg = tokens.fitClearance;
        case MeasurementStatus.reworkable:
          badgeText = 'Reworkable';
          badgeBg = tokens.fitTransitionBg;
          badgeFg = tokens.fitTransition;
        case MeasurementStatus.outOfSpec:
          badgeText = 'Out of Spec';
          badgeBg = tokens.fitInterferenceBg;
          badgeFg = tokens.fitInterference;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        IsoSpacing.xxl,
        IsoSpacing.xxl,
        IsoSpacing.xxl,
        IsoSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'RADIUS WEAR',
              overflow: TextOverflow.ellipsis,
              style: IsoTypography.brandTag(tokens.textMuted),
            ),
          ),
          const SizedBox(width: IsoSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const Key('wear_status_badge'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(IsoRadii.badge),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: badgeFg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(badgeText, style: IsoTypography.fitBadge(badgeFg)),
                  ],
                ),
              ),
              const SizedBox(width: IsoSpacing.sm),
              InkWell(
                borderRadius: BorderRadius.circular(IsoRadii.track),
                onTap: onToggleTheme,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: tokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(IsoRadii.track),
                    border: Border.all(color: tokens.borderHairline),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    themeMode == ThemeMode.dark
                        ? Icons.wb_sunny_outlined
                        : Icons.dark_mode_outlined,
                    size: 15,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SegmentedPair<T> extends StatelessWidget {
  const _SegmentedPair({
    required this.leftKey,
    required this.rightKey,
    required this.leftValue,
    required this.rightValue,
    required this.leftLabel,
    required this.rightLabel,
    required this.selected,
    required this.onChanged,
  });

  final Key leftKey;
  final Key rightKey;
  final T leftValue;
  final T rightValue;
  final String leftLabel;
  final String rightLabel;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.field),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegmentItem(
              key: leftKey,
              label: leftLabel,
              active: selected == leftValue,
              onTap: () => onChanged(leftValue),
            ),
          ),
          Expanded(
            child: _SegmentItem(
              key: rightKey,
              label: rightLabel,
              active: selected == rightValue,
              onTap: () => onChanged(rightValue),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentItem extends StatelessWidget {
  const _SegmentItem({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return InkWell(
      borderRadius: BorderRadius.circular(IsoRadii.chip),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 7),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? tokens.accentHole : Colors.transparent,
          borderRadius: BorderRadius.circular(IsoRadii.chip),
        ),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: active ? tokens.chipSelectedHoleFg : tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SyncedToleranceCard extends StatelessWidget {
  const _SyncedToleranceCard({
    required this.label,
    required this.minLimitMm,
    required this.maxLimitMm,
  });

  final String label;
  final double? minLimitMm;
  final double? maxLimitMm;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: IsoSpacing.lg,
        vertical: IsoSpacing.md,
      ),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.field),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SYNCED FROM FITS',
                  style: IsoTypography.fieldLabel(tokens.textMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: IsoTypography.nominalInput(tokens.accentHole),
                ),
              ],
            ),
          ),
          const SizedBox(width: IsoSpacing.sm),
          if (minLimitMm != null && maxLimitMm != null)
            Text(
              '${minLimitMm!.toStringAsFixed(3)} – ${maxLimitMm!.toStringAsFixed(3)} mm',
              style: IsoTypography.mono(
                tokens.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
        ],
      ),
    );
  }
}

class _CustomToleranceCard extends StatelessWidget {
  const _CustomToleranceCard({
    required this.nominalController,
    required this.upperController,
    required this.lowerController,
    required this.onNominalChanged,
    required this.onUpperChanged,
    required this.onLowerChanged,
  });

  final TextEditingController nominalController;
  final TextEditingController upperController;
  final TextEditingController lowerController;
  final ValueChanged<String> onNominalChanged;
  final ValueChanged<String> onUpperChanged;
  final ValueChanged<String> onLowerChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _NumericInputBox(
            fieldKey: const Key('wear_custom_nominal_input'),
            label: 'NOMINAL',
            unit: 'mm',
            controller: nominalController,
            onChanged: onNominalChanged,
          ),
        ),
        const SizedBox(width: IsoSpacing.xs),
        Expanded(
          child: _NumericInputBox(
            fieldKey: const Key('wear_custom_upper_input'),
            label: 'UPPER DEV',
            unit: 'mm',
            controller: upperController,
            onChanged: onUpperChanged,
          ),
        ),
        const SizedBox(width: IsoSpacing.xs),
        Expanded(
          child: _NumericInputBox(
            fieldKey: const Key('wear_custom_lower_input'),
            label: 'LOWER DEV',
            unit: 'mm',
            controller: lowerController,
            onChanged: onLowerChanged,
          ),
        ),
      ],
    );
  }
}

class _NumericInputBox extends StatelessWidget {
  const _NumericInputBox({
    required this.fieldKey,
    required this.label,
    required this.unit,
    required this.controller,
    required this.onChanged,
    this.hintText,
    this.trailingAction,
  });

  final Key fieldKey;
  final String label;
  final String unit;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String? hintText;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.field),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: IsoTypography.fieldLabel(tokens.textMuted),
                ),
              ),
              const SizedBox(width: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    unit,
                    style: IsoTypography.mono(tokens.textMuted, fontSize: 9.5),
                  ),
                  if (trailingAction != null) ...[
                    const SizedBox(width: 6),
                    trailingAction!,
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 3),
          TextField(
            key: fieldKey,
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            style: IsoTypography.nominalInput(tokens.textPrimary),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              hintText: hintText,
              hintStyle: IsoTypography.nominalInput(tokens.textMuted),
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AimPointCard extends StatelessWidget {
  const _AimPointCard({
    required this.aimPercent,
    required this.targetDiameterMm,
    required this.onChanged,
  });

  final double aimPercent;
  final double? targetDiameterMm;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        IsoSpacing.lg,
        IsoSpacing.md,
        IsoSpacing.lg,
        IsoSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.field),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'TARGET AIM IN BAND (${aimPercent.round()}%)',
                  overflow: TextOverflow.ellipsis,
                  style: IsoTypography.fieldLabel(tokens.textMuted),
                ),
              ),
              const SizedBox(width: IsoSpacing.xs),
              if (targetDiameterMm != null)
                Text(
                  'Ø${targetDiameterMm!.toStringAsFixed(4)} mm',
                  style: IsoTypography.mono(
                    tokens.accentHole,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          Slider(
            key: const Key('wear_aim_slider'),
            value: aimPercent,
            min: 0,
            max: 100,
            divisions: 20,
            activeColor: tokens.accentHole,
            inactiveColor: tokens.borderStrong,
            onChanged: onChanged,
          ),
          Row(
            children: [
              for (final preset in const [0.0, 25.0, 50.0, 75.0, 100.0]) ...[
                Expanded(
                  child: InkWell(
                    key: Key('wear_aim_preset_${preset.toInt()}'),
                    borderRadius: BorderRadius.circular(IsoRadii.chip),
                    onTap: () => onChanged(preset),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: (aimPercent - preset).abs() < 0.5
                            ? tokens.accentHoleFill
                            : tokens.surfaceRecessed,
                        borderRadius: BorderRadius.circular(IsoRadii.chip),
                        border: Border.all(
                          color: (aimPercent - preset).abs() < 0.5
                              ? tokens.accentHole
                              : tokens.borderHairline,
                        ),
                      ),
                      child: Text(
                        preset == 0
                            ? 'Min'
                            : preset == 50
                            ? 'Mid'
                            : preset == 100
                            ? 'Max'
                            : '${preset.toInt()}%',
                        style: IsoTypography.mono(
                          (aimPercent - preset).abs() < 0.5
                              ? tokens.accentHole
                              : tokens.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                if (preset != 100.0) const SizedBox(width: IsoSpacing.xxs),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _WearReadoutCard extends StatelessWidget {
  const _WearReadoutCard({required this.result});

  final WearResult result;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final wearColor = switch (result.direction) {
      WearDirection.onTarget => tokens.fitClearance,
      WearDirection.cutMore => tokens.accentHole,
      WearDirection.cutLess => tokens.fitTransition,
    };

    return Container(
      key: const Key('wear_result_card'),
      padding: const EdgeInsets.all(IsoSpacing.xl),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.panel),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(IsoSpacing.md),
                  decoration: BoxDecoration(
                    color: tokens.surfaceRecessed,
                    borderRadius: BorderRadius.circular(IsoRadii.field),
                    border: Border.all(color: wearColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RADIUS WEAR (ΔR)',
                        style: IsoTypography.fieldLabel(tokens.textMuted),
                      ),
                      const SizedBox(height: IsoSpacing.xxs),
                      Text(
                        formatSignedWearMm(result.radiusWearDeltaMm),
                        key: const Key('wear_radius_delta_value'),
                        style: IsoTypography.camValue(wearColor),
                      ),
                      Text(
                        'mm (${formatSignedWearMicrons(result.radiusWearDeltaMm)})',
                        style: IsoTypography.mono(
                          tokens.textSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: IsoSpacing.sm),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(IsoSpacing.md),
                  decoration: BoxDecoration(
                    color: tokens.surfaceRecessed,
                    borderRadius: BorderRadius.circular(IsoRadii.field),
                    border: Border.all(color: tokens.borderHairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DIAMETER WEAR (ΔD)',
                        style: IsoTypography.fieldLabel(tokens.textMuted),
                      ),
                      const SizedBox(height: IsoSpacing.xxs),
                      Text(
                        formatSignedWearMm(result.diameterWearDeltaMm),
                        key: const Key('wear_diameter_delta_value'),
                        style: IsoTypography.camValue(tokens.textPrimary),
                      ),
                      Text(
                        'mm (${formatSignedWearMicrons(result.diameterWearDeltaMm)})',
                        style: IsoTypography.mono(
                          tokens.textSecondary,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (result.hasPreFinishStock) ...[
            const SizedBox(height: IsoSpacing.md),
            _WearMetricRow(
              label: 'Predicted Finish Ø (at current wear)',
              value:
                  'Ø${result.predictedFinishDiameterMm.toStringAsFixed(4)} mm',
              valueKey: const Key('wear_predicted_finish_value'),
              valueColor: tokens.textPrimary,
            ),
          ],
          if (result.expectedProbedDiameterMm != null) ...[
            const SizedBox(height: IsoSpacing.xs),
            _WearMetricRow(
              label: result.hasPreFinishStock
                  ? 'Expected Pre-Finish Ø'
                  : 'Programmed Nominal Ø',
              value:
                  'Ø${result.expectedProbedDiameterMm!.toStringAsFixed(4)} mm',
              valueKey: const Key('wear_expected_probed_value'),
              valueColor: tokens.textSecondary,
            ),
          ],
          if (result.toolErrorVsProgramMm != null) ...[
            const SizedBox(height: IsoSpacing.xs),
            _WearMetricRow(
              label: 'Cutter Error vs Program',
              value:
                  '${formatSignedWearMm(result.toolErrorVsProgramMm!)} mm '
                  '(${formatSignedWearMicrons(result.toolErrorVsProgramMm!)})',
              valueKey: const Key('wear_tool_error_value'),
              valueColor: tokens.textPrimary,
            ),
          ],
          if (result.newRadiusWearMm != null) ...[
            const SizedBox(height: IsoSpacing.md),
            _WearMetricRow(
              label: 'New Control Radius Wear',
              value: '${formatSignedWearMm(result.newRadiusWearMm!)} mm',
              valueKey: const Key('wear_new_radius_value'),
              valueColor: wearColor,
              fontSize: 13.5,
            ),
          ],
          const SizedBox(height: IsoSpacing.md),
          Text(
            result.operatorGuidance,
            style: TextStyle(fontSize: 12, color: tokens.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _WearMetricRow extends StatelessWidget {
  const _WearMetricRow({
    required this.label,
    required this.value,
    required this.valueColor,
    this.valueKey,
    this.fontSize = 12.5,
  });

  final String label;
  final String value;
  final Color valueColor;
  final Key? valueKey;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, color: tokens.textSecondary),
          ),
        ),
        const SizedBox(width: IsoSpacing.sm),
        Text(
          value,
          key: valueKey,
          style: IsoTypography.mono(
            valueColor,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
