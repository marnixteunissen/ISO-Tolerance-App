import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/wear/wear.dart';
import '../../state/calculator_providers.dart';
import '../../state/wear_providers.dart';
import '../theme/iso_theme_tokens.dart';
import '../widgets/tolerance_band_bar.dart';

enum _WearDrawer { target, setup }

/// Unified CNC milling radius wear (`G41`/`G42`) compensation calculator screen
/// matching `design/mockups/07_unified_radius_wear.html`.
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
  late final FocusNode _measuredFocusNode;

  _WearDrawer? _openDrawer;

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
    _measuredFocusNode = FocusNode()..addListener(() => setState(() {}));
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
    _measuredFocusNode.dispose();
    super.dispose();
  }

  void _toggleDrawer(_WearDrawer? drawer) {
    setState(() {
      _openDrawer = _openDrawer == drawer ? null : drawer;
    });
  }

  void _applyStockQuick(double value, WearInputNotifier notifier) {
    final text = value == 0 ? '' : value.toStringAsFixed(2);
    _progStockController.text = text;
    notifier.setProgrammedStockText(text);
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
    final calcState = ref.watch(calculatorProvider);
    final calcNotifier = ref.read(calculatorProvider.notifier);
    final tokens = context.isoTokens;
    final result = computed.validResult;

    final hasStock =
        inputs.programmedStockText.trim().isNotEmpty &&
        (double.tryParse(inputs.programmedStockText.trim()) ?? 0) > 0;
    final hasCurrentR =
        inputs.currentWearText.trim().isNotEmpty &&
        double.tryParse(inputs.currentWearText.trim()) != null;
    final hasProgNom =
        inputs.programmedNominalText.trim().isNotEmpty &&
        double.tryParse(inputs.programmedNominalText.trim()) != null;
    final hasActiveSetup = hasStock || hasCurrentR || hasProgNom;

    final String setupSummary;
    if (hasStock) {
      final stk = double.tryParse(inputs.programmedStockText.trim()) ?? 0;
      setupSummary = '${stk.toStringAsFixed(2)} stk';
    } else if (hasCurrentR) {
      final r = double.tryParse(inputs.currentWearText.trim()) ?? 0;
      final sign = r > 0 ? '+' : '';
      setupSummary = 'R $sign${r.toStringAsFixed(3)}';
    } else {
      setupSummary = 'Finish';
    }

    return Scaffold(
      backgroundColor: tokens.surfaceCanvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _WearHeader(
                    result: result,
                    themeMode: calcState.themeMode,
                    onToggleTheme: calcNotifier.toggleTheme,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      IsoSpacing.xxl,
                      IsoSpacing.xxs,
                      IsoSpacing.xxl,
                      14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Hero Floating Callout Pill (Probed Ø | Target | Setup)
                        _WearCalloutPill(
                          measuredController: _measuredController,
                          measuredFocusNode: _measuredFocusNode,
                          hasError: computed.errorMessage != null,
                          targetModeLabel:
                              '${inputs.featureType.shortLabel} · '
                              '${inputs.source == ToleranceSource.iso286 ? 'ISO' : 'Custom'}',
                          targetLabel: computed.toleranceLabel,
                          targetActive: _openDrawer == _WearDrawer.target,
                          setupSummary: setupSummary,
                          setupActive: _openDrawer == _WearDrawer.setup,
                          hasActiveSetup: hasActiveSetup,
                          onMeasuredChanged: notifier.setMeasuredText,
                          onTapTarget: () => _toggleDrawer(_WearDrawer.target),
                          onTapSetup: () => _toggleDrawer(_WearDrawer.setup),
                        ),

                        // Inline Target & Limits Drawer
                        if (_openDrawer == _WearDrawer.target) ...[
                          const SizedBox(height: IsoSpacing.md),
                          _TargetDrawerPanel(
                            inputs: inputs,
                            toleranceLabel: computed.toleranceLabel,
                            minLimitMm: computed.minLimitMm,
                            maxLimitMm: computed.maxLimitMm,
                            customNominalController: _customNominalController,
                            customUpperController: _customUpperController,
                            customLowerController: _customLowerController,
                            onFeatureChanged: notifier.setFeatureType,
                            onSourceChanged: notifier.setSource,
                            onCustomNominalChanged:
                                notifier.setCustomNominalText,
                            onCustomUpperChanged:
                                notifier.setCustomUpperDevText,
                            onCustomLowerChanged:
                                notifier.setCustomLowerDevText,
                            onDone: () => _toggleDrawer(null),
                          ),
                        ],

                        // Inline Pre-Finish Stock & Control Wear Drawer
                        if (_openDrawer == _WearDrawer.setup) ...[
                          const SizedBox(height: IsoSpacing.md),
                          _SetupDrawerPanel(
                            stockController: _progStockController,
                            progNominalController: _progNominalController,
                            currentWearController: _currentWearController,
                            progNominalHint: computed.minLimitMm != null
                                ? formatNominal(
                                    computed.minLimitMm!.floorToDouble(),
                                  )
                                : '25',
                            hasStockText: inputs.programmedStockText
                                .trim()
                                .isNotEmpty,
                            onStockChanged: notifier.setProgrammedStockText,
                            onStockQuickTap: (v) =>
                                _applyStockQuick(v, notifier),
                            onClearStock: () {
                              _progStockController.clear();
                              notifier.setProgrammedStockText('');
                            },
                            onProgNominalChanged:
                                notifier.setProgrammedNominalText,
                            onCurrentWearChanged: notifier.setCurrentWearText,
                            onDone: () => _toggleDrawer(null),
                          ),
                        ],

                        if (computed.errorMessage != null) ...[
                          const SizedBox(height: IsoSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              computed.errorMessage!,
                              key: const Key('wear_validation_error'),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.fitInterference,
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: IsoSpacing.md),

                        // Compact Target Aim Strip
                        _CompactAimStrip(
                          aimPercent: inputs.aimPercent,
                          targetDiameterMm: result?.targetDiameterMm,
                          onChanged: notifier.setAimPercent,
                        ),
                      ],
                    ),
                  ),

                  if (result != null) ...[
                    // Full-Bleed Open-Air Technical Cutter Wall & Band Diagram
                    ToleranceBandBar(
                      result: result,
                      toleranceLabel: computed.toleranceLabel,
                      showHatching: calcState.showHatching,
                      onToggleHatching: calcNotifier.toggleHatching,
                    ),

                    // Two-Column Hairline Typographic Readout
                    _WearReadoutGrid(result: result),

                    // Compact Hairline Context & Operator Guidance Strip
                    _WearContextStrip(result: result),

                    // One-Tap Copy Footer
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        IsoSpacing.xxl,
                        IsoSpacing.xs,
                        IsoSpacing.xxl,
                        IsoSpacing.xxl,
                      ),
                      child: SizedBox(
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
                    ),
                  ],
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

class _WearCalloutPill extends StatelessWidget {
  const _WearCalloutPill({
    required this.measuredController,
    required this.measuredFocusNode,
    required this.hasError,
    required this.targetModeLabel,
    required this.targetLabel,
    required this.targetActive,
    required this.setupSummary,
    required this.setupActive,
    required this.hasActiveSetup,
    required this.onMeasuredChanged,
    required this.onTapTarget,
    required this.onTapSetup,
  });

  final TextEditingController measuredController;
  final FocusNode measuredFocusNode;
  final bool hasError;
  final String targetModeLabel;
  final String targetLabel;
  final bool targetActive;
  final String setupSummary;
  final bool setupActive;
  final bool hasActiveSetup;
  final ValueChanged<String> onMeasuredChanged;
  final VoidCallback onTapTarget;
  final VoidCallback onTapSetup;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final boxBorderColor = hasError
        ? tokens.fitInterference
        : (measuredFocusNode.hasFocus
              ? tokens.accentIndicator
              : Colors.transparent);

    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.pill),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cell 1: Probed Ø (Recessed direct numeric input)
            Expanded(
              flex: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tokens.surfaceRecessed,
                  borderRadius: BorderRadius.circular(IsoRadii.field),
                  border: Border.all(color: boxBorderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'PROBED Ø',
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                        Text(
                          'mm',
                          style: IsoTypography.mono(
                            tokens.textMuted,
                            fontSize: 9.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          'Ø',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: tokens.textMuted,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          child: TextField(
                            key: const Key('wear_measured_input'),
                            controller: measuredController,
                            focusNode: measuredFocusNode,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                              signed: false,
                            ),
                            style: IsoTypography.nominalInput(
                              tokens.textPrimary,
                            ).copyWith(fontSize: 18),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                            ),
                            onChanged: onMeasuredChanged,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 4),

            // Cell 2: Target / Tolerance Trigger
            Expanded(
              flex: 11,
              child: _PillTriggerCell(
                triggerKey: const Key('wear_target_trigger'),
                label: targetModeLabel.toUpperCase(),
                value: targetLabel,
                valueColor: tokens.accentHole,
                active: targetActive,
                onTap: onTapTarget,
              ),
            ),
            const SizedBox(width: 4),

            // Cell 3: Setup (Pre-Finish Stock / Current R) Trigger
            Expanded(
              flex: 9,
              child: _PillTriggerCell(
                triggerKey: const Key('wear_setup_trigger'),
                label: 'SETUP',
                value: setupSummary,
                valueColor: tokens.textPrimary,
                active: setupActive,
                showDot: hasActiveSetup,
                onTap: onTapSetup,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillTriggerCell extends StatelessWidget {
  const _PillTriggerCell({
    required this.triggerKey,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.active,
    required this.onTap,
    this.showDot = false,
  });

  final Key triggerKey;
  final String label;
  final String value;
  final Color valueColor;
  final bool active;
  final bool showDot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return InkWell(
      key: triggerKey,
      borderRadius: BorderRadius.circular(IsoRadii.field),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: active ? tokens.surfaceRecessed : Colors.transparent,
          borderRadius: BorderRadius.circular(IsoRadii.field),
          border: Border.all(
            color: active ? tokens.borderStrong : Colors.transparent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: IsoTypography.fieldLabel(tokens.textMuted),
                  ),
                ),
                if (showDot) ...[
                  const SizedBox(width: 4),
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: tokens.accentHole,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: valueColor,
                      fontFeatures: IsoTypography.tabularFeatures,
                    ),
                  ),
                ),
                Text(
                  '▾',
                  style: TextStyle(
                    fontSize: 10,
                    color: tokens.textMuted.withValues(alpha: 0.65),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TargetDrawerPanel extends StatelessWidget {
  const _TargetDrawerPanel({
    required this.inputs,
    required this.toleranceLabel,
    required this.minLimitMm,
    required this.maxLimitMm,
    required this.customNominalController,
    required this.customUpperController,
    required this.customLowerController,
    required this.onFeatureChanged,
    required this.onSourceChanged,
    required this.onCustomNominalChanged,
    required this.onCustomUpperChanged,
    required this.onCustomLowerChanged,
    required this.onDone,
  });

  final WearInputState inputs;
  final String toleranceLabel;
  final double? minLimitMm;
  final double? maxLimitMm;
  final TextEditingController customNominalController;
  final TextEditingController customUpperController;
  final TextEditingController customLowerController;
  final ValueChanged<FeatureType> onFeatureChanged;
  final ValueChanged<ToleranceSource> onSourceChanged;
  final ValueChanged<String> onCustomNominalChanged;
  final ValueChanged<String> onCustomUpperChanged;
  final ValueChanged<String> onCustomLowerChanged;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.all(IsoSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.panel),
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
                  'FEATURE & TOLERANCE LIMITS',
                  overflow: TextOverflow.ellipsis,
                  style: IsoTypography.fieldLabel(tokens.textSecondary),
                ),
              ),
              InkWell(
                onTap: onDone,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    'Done',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.accentIndicator,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: IsoSpacing.md),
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
                  onChanged: onFeatureChanged,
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
                  onChanged: onSourceChanged,
                ),
              ),
            ],
          ),
          const SizedBox(height: IsoSpacing.md),
          if (inputs.source == ToleranceSource.iso286)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: IsoSpacing.md,
                vertical: IsoSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: tokens.surfaceRecessed,
                borderRadius: BorderRadius.circular(IsoRadii.track),
                border: Border.all(color: tokens.borderHairline),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Synced: $toleranceLabel',
                      overflow: TextOverflow.ellipsis,
                      style: IsoTypography.mono(
                        tokens.accentHole,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (minLimitMm != null && maxLimitMm != null)
                    Text(
                      '${minLimitMm!.toStringAsFixed(3)} – ${maxLimitMm!.toStringAsFixed(3)} mm',
                      style: IsoTypography.mono(
                        tokens.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                ],
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _MiniNumericField(
                    fieldKey: const Key('wear_custom_nominal_input'),
                    label: 'NOMINAL',
                    unit: 'mm',
                    controller: customNominalController,
                    onChanged: onCustomNominalChanged,
                  ),
                ),
                const SizedBox(width: IsoSpacing.xs),
                Expanded(
                  child: _MiniNumericField(
                    fieldKey: const Key('wear_custom_upper_input'),
                    label: 'UPPER',
                    unit: 'mm',
                    controller: customUpperController,
                    onChanged: onCustomUpperChanged,
                  ),
                ),
                const SizedBox(width: IsoSpacing.xs),
                Expanded(
                  child: _MiniNumericField(
                    fieldKey: const Key('wear_custom_lower_input'),
                    label: 'LOWER',
                    unit: 'mm',
                    controller: customLowerController,
                    onChanged: onCustomLowerChanged,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _SetupDrawerPanel extends StatelessWidget {
  const _SetupDrawerPanel({
    required this.stockController,
    required this.progNominalController,
    required this.currentWearController,
    required this.progNominalHint,
    required this.hasStockText,
    required this.onStockChanged,
    required this.onStockQuickTap,
    required this.onClearStock,
    required this.onProgNominalChanged,
    required this.onCurrentWearChanged,
    required this.onDone,
  });

  final TextEditingController stockController;
  final TextEditingController progNominalController;
  final TextEditingController currentWearController;
  final String progNominalHint;
  final bool hasStockText;
  final ValueChanged<String> onStockChanged;
  final ValueChanged<double> onStockQuickTap;
  final VoidCallback onClearStock;
  final ValueChanged<String> onProgNominalChanged;
  final ValueChanged<String> onCurrentWearChanged;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.all(IsoSpacing.lg),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.panel),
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
                  'PRE-FINISH STOCK & CONTROL WEAR',
                  overflow: TextOverflow.ellipsis,
                  style: IsoTypography.fieldLabel(tokens.textSecondary),
                ),
              ),
              InkWell(
                onTap: onDone,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Text(
                    'Done',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.accentIndicator,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: IsoSpacing.sm),
          Wrap(
            spacing: IsoSpacing.xs,
            runSpacing: IsoSpacing.xs,
            children: [
              for (final preset in const [0.0, 0.05, 0.10, 0.20])
                InkWell(
                  borderRadius: BorderRadius.circular(IsoRadii.chip),
                  onTap: () => onStockQuickTap(preset),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceRecessed,
                      borderRadius: BorderRadius.circular(IsoRadii.chip),
                      border: Border.all(color: tokens.borderHairline),
                    ),
                    child: Text(
                      preset == 0
                          ? '0 (Finish)'
                          : '${preset.toStringAsFixed(2)}/side',
                      style: IsoTypography.mono(
                        tokens.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: IsoSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MiniNumericField(
                  fieldKey: const Key('wear_prog_stock_input'),
                  label: 'STOCK/SIDE',
                  unit: 'mm',
                  hintText: '0.000',
                  controller: stockController,
                  onChanged: onStockChanged,
                  trailingAction: hasStockText
                      ? InkWell(
                          key: const Key('wear_clear_stock_btn'),
                          onTap: onClearStock,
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
              const SizedBox(width: IsoSpacing.xs),
              Expanded(
                child: _MiniNumericField(
                  fieldKey: const Key('wear_prog_nominal_input'),
                  label: 'PROG Ø',
                  unit: 'opt',
                  hintText: progNominalHint,
                  controller: progNominalController,
                  onChanged: onProgNominalChanged,
                ),
              ),
              const SizedBox(width: IsoSpacing.xs),
              Expanded(
                child: _MiniNumericField(
                  fieldKey: const Key('wear_current_input'),
                  label: 'CURRENT R',
                  unit: 'opt',
                  hintText: '0.000',
                  controller: currentWearController,
                  onChanged: onCurrentWearChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompactAimStrip extends StatelessWidget {
  const _CompactAimStrip({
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
                  'Target aim',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: tokens.textMuted),
                ),
              ),
              if (targetDiameterMm != null) ...[
                const SizedBox(width: IsoSpacing.sm),
                Flexible(
                  child: Text(
                    'Aim Ø${targetDiameterMm!.toStringAsFixed(4)} mm (${aimPercent.round()}%)',
                    overflow: TextOverflow.ellipsis,
                    style: IsoTypography.mono(
                      tokens.accentHole,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 5),
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: tokens.surfaceRecessed,
            borderRadius: BorderRadius.circular(IsoRadii.track),
            border: Border.all(color: tokens.borderHairline),
          ),
          child: Row(
            children: [
              for (final preset in const [0.0, 25.0, 50.0, 75.0, 100.0]) ...[
                Expanded(
                  child: InkWell(
                    key: Key('wear_aim_preset_${preset.toInt()}'),
                    borderRadius: BorderRadius.circular(7),
                    onTap: () => onChanged(preset),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: (aimPercent - preset).abs() < 0.5
                            ? tokens.surfaceElevated
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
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
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _WearReadoutGrid extends StatelessWidget {
  const _WearReadoutGrid({required this.result});

  final WearResult result;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final wearColor = switch (result.direction) {
      WearDirection.onTarget => tokens.fitClearance,
      WearDirection.cutMore => tokens.accentHole,
      WearDirection.cutLess => tokens.fitTransition,
    };
    final dirLabel = switch (result.direction) {
      WearDirection.onTarget => 'On Target',
      WearDirection.cutMore => 'Cut More',
      WearDirection.cutLess => 'Cut Less',
    };

    return IntrinsicHeight(
      key: const Key('wear_result_card'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'RADIUS WEAR (ΔR)',
                          overflow: TextOverflow.ellipsis,
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        dirLabel,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: wearColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatSignedWearMm(result.radiusWearDeltaMm),
                    key: const Key('wear_radius_delta_value'),
                    style: IsoTypography.camValue(wearColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'mm (${formatSignedWearMicrons(result.radiusWearDeltaMm)})',
                    style: IsoTypography.mono(
                      tokens.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(width: 1, color: tokens.borderHairline),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          'DIAM. WEAR (ΔD)',
                          overflow: TextOverflow.ellipsis,
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                      ),
                      Text(
                        '2×ΔR',
                        style: IsoTypography.mono(
                          tokens.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatSignedWearMm(result.diameterWearDeltaMm),
                    key: const Key('wear_diameter_delta_value'),
                    style: IsoTypography.camValue(tokens.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'mm (${formatSignedWearMicrons(result.diameterWearDeltaMm)})',
                    style: IsoTypography.mono(
                      tokens.textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WearContextStrip extends StatelessWidget {
  const _WearContextStrip({required this.result});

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
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.borderHairline)),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: IsoSpacing.xxl,
        vertical: IsoSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (result.hasPreFinishStock)
            _WearMetricRow(
              label: 'Predicted Finish Ø',
              value:
                  'Ø${result.predictedFinishDiameterMm.toStringAsFixed(4)} mm',
              valueKey: const Key('wear_predicted_finish_value'),
              valueColor: tokens.textPrimary,
            ),
          if (result.expectedProbedDiameterMm != null)
            _WearMetricRow(
              label: result.hasPreFinishStock
                  ? 'Expected Pre-Finish Ø'
                  : 'Programmed Nominal Ø',
              value:
                  'Ø${result.expectedProbedDiameterMm!.toStringAsFixed(4)} mm',
              valueKey: const Key('wear_expected_probed_value'),
              valueColor: tokens.textSecondary,
            ),
          if (result.toolErrorVsProgramMm != null)
            _WearMetricRow(
              label: 'Cutter Error vs Program',
              value:
                  '${formatSignedWearMm(result.toolErrorVsProgramMm!)} mm '
                  '(${formatSignedWearMicrons(result.toolErrorVsProgramMm!)})',
              valueKey: const Key('wear_tool_error_value'),
              valueColor: tokens.textPrimary,
            ),
          if (result.newRadiusWearMm != null)
            _WearMetricRow(
              label: 'New Control Radius Wear',
              value: '${formatSignedWearMm(result.newRadiusWearMm!)} mm',
              valueKey: const Key('wear_new_radius_value'),
              valueColor: wearColor,
            ),
          Text(
            result.operatorGuidance,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.38,
              color: tokens.textSecondary,
            ),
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
  });

  final String label;
  final String value;
  final Color valueColor;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: tokens.textSecondary),
            ),
          ),
          const SizedBox(width: IsoSpacing.sm),
          Text(
            value,
            key: valueKey,
            style: IsoTypography.mono(
              valueColor,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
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
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: tokens.surfaceRecessed,
        borderRadius: BorderRadius.circular(IsoRadii.track),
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
        padding: const EdgeInsets.symmetric(vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? tokens.accentHole : Colors.transparent,
          borderRadius: BorderRadius.circular(IsoRadii.chip),
        ),
        child: Text(
          label,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: active ? tokens.chipSelectedHoleFg : tokens.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MiniNumericField extends StatelessWidget {
  const _MiniNumericField({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.surfaceRecessed,
        borderRadius: BorderRadius.circular(IsoRadii.track),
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
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: tokens.textMuted,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    unit,
                    style: IsoTypography.mono(tokens.textMuted, fontSize: 9),
                  ),
                  if (trailingAction != null) ...[
                    const SizedBox(width: 4),
                    trailingAction!,
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 2),
          TextField(
            key: fieldKey,
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            style: IsoTypography.mono(
              tokens.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              hintText: hintText,
              hintStyle: IsoTypography.mono(tokens.textMuted, fontSize: 14),
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
