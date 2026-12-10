import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/wear/wear.dart';
import '../../state/app_shell_providers.dart';
import '../../state/calculator_providers.dart';
import '../../state/wear_providers.dart';
import '../theme/iso_theme_tokens.dart';
import '../widgets/tolerance_band_bar.dart';

enum _WearActiveParam { stock, probed, aim }

enum _StockInputMode { wallStock, progDiameter }

/// Organic CNC milling radius wear (`G41`/`G42`) compensation screen matching
/// `design/mockups/10_wear_v2_workflow.html` with zero layout shift, seamless
/// Fits ↔ Wear sync, shared vernier caliper scrubber, and corner copy icon.
class RadiusWearScreen extends ConsumerStatefulWidget {
  const RadiusWearScreen({super.key});

  @override
  ConsumerState<RadiusWearScreen> createState() => _RadiusWearScreenState();
}

class _RadiusWearScreenState extends ConsumerState<RadiusWearScreen> {
  late final TextEditingController _measuredController;
  late final TextEditingController _stockController;
  late final TextEditingController _aimController;
  late final TextEditingController _currentWearController;

  _WearActiveParam _activeParam = _WearActiveParam.probed;
  _StockInputMode _stockMode = _StockInputMode.wallStock;
  double _dragAccumPx = 0;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(wearInputProvider);
    _measuredController = TextEditingController(text: initial.measuredText);
    _stockController = TextEditingController(
      text: initial.programmedStockText.isEmpty
          ? '0.000'
          : initial.programmedStockText,
    );
    _aimController = TextEditingController(
      text: initial.aimPercent.round().toString(),
    );
    _currentWearController = TextEditingController(
      text: initial.currentWearText,
    );
  }

  @override
  void dispose() {
    _measuredController.dispose();
    _stockController.dispose();
    _aimController.dispose();
    _currentWearController.dispose();
    super.dispose();
  }

  void _setControllerText(TextEditingController c, String text) {
    if (c.text == text) return;
    c.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  double _parseOr(String raw, double fallback) {
    return double.tryParse(raw.trim().replaceAll(',', '.')) ?? fallback;
  }

  void _toggleStockMode(
    WearInputState inputs,
    WearInputNotifier notifier,
    double nominalMm,
  ) {
    final stock = _parseOr(inputs.programmedStockText, 0.0);
    final progNom = double.tryParse(
      inputs.programmedNominalText.trim().replaceAll(',', '.'),
    );
    final effectiveNom = progNom ?? nominalMm;
    final progD = inputs.featureType == FeatureType.hole
        ? effectiveNom - 2.0 * stock
        : effectiveNom + 2.0 * stock;

    setState(() {
      _stockMode = _stockMode == _StockInputMode.wallStock
          ? _StockInputMode.progDiameter
          : _StockInputMode.wallStock;
      _activeParam = _WearActiveParam.stock;
    });

    if (_stockMode == _StockInputMode.wallStock) {
      _setControllerText(_stockController, stock.toStringAsFixed(3));
    } else {
      _setControllerText(_stockController, progD.toStringAsFixed(3));
    }
  }

  void _onStockFieldChanged(
    String raw,
    WearInputState inputs,
    WearInputNotifier notifier,
    double nominalMm,
  ) {
    final val = double.tryParse(raw.trim().replaceAll(',', '.'));
    if (_stockMode == _StockInputMode.wallStock) {
      notifier.setProgrammedStockText(raw);
      return;
    }
    if (val == null || val <= 0) return;
    // In Prog Ø mode, preserve signed finish targets cleanly without clamping
    // away CAM targets inside [min, max]: if cutting stock remains relative to
    // nominal, store it as radial stock; otherwise store as programmed nominal.
    final radialDiff = inputs.featureType == FeatureType.hole
        ? (nominalMm - val) / 2.0
        : (val - nominalMm) / 2.0;
    if (radialDiff > 1e-6) {
      notifier.setProgrammedNominalText(nominalMm.toStringAsFixed(3));
      notifier.setProgrammedStockText(radialDiff.toStringAsFixed(4));
    } else {
      notifier.setProgrammedNominalText(val.toStringAsFixed(4));
      notifier.setProgrammedStockText('');
    }
  }

  void _onScrubDelta(
    double deltaPx,
    WearInputState inputs,
    WearInputNotifier notifier,
    double nominalMm,
  ) {
    _dragAccumPx += deltaPx;
    const pxPerStep = 9.0;
    final steps = (-_dragAccumPx / pxPerStep).truncate();
    if (steps == 0) return;
    _dragAccumPx += steps * pxPerStep;

    switch (_activeParam) {
      case _WearActiveParam.probed:
        final current = _parseOr(inputs.measuredText, nominalMm);
        final next = (current + steps * 0.001).clamp(0.1, 600.0);
        final text = next.toStringAsFixed(3);
        _setControllerText(_measuredController, text);
        notifier.setMeasuredText(text);
      case _WearActiveParam.stock:
        if (_stockMode == _StockInputMode.wallStock) {
          final current = _parseOr(inputs.programmedStockText, 0.0);
          final next = (current + steps * 0.01).clamp(0.0, 10.0);
          final text = next.toStringAsFixed(3);
          _setControllerText(_stockController, text);
          notifier.setProgrammedStockText(next == 0 ? '' : text);
        } else {
          final current = _parseOr(_stockController.text, nominalMm);
          final next = (current + steps * 0.01).clamp(0.1, 600.0);
          final text = next.toStringAsFixed(3);
          _setControllerText(_stockController, text);
          _onStockFieldChanged(text, inputs, notifier, nominalMm);
        }
      case _WearActiveParam.aim:
        final next = (inputs.aimPercent + steps * 5.0).clamp(0.0, 100.0);
        _setControllerText(_aimController, next.round().toString());
        notifier.setAimPercent(next);
    }
  }

  void _runQuickAction(
    WearInputState inputs,
    WearInputNotifier notifier,
    double nominalMm,
  ) {
    switch (_activeParam) {
      case _WearActiveParam.stock:
        notifier.setProgrammedStockText('');
        notifier.setProgrammedNominalText('');
        _setControllerText(
          _stockController,
          _stockMode == _StockInputMode.wallStock
              ? '0.000'
              : nominalMm.toStringAsFixed(3),
        );
      case _WearActiveParam.probed:
        final stock = _parseOr(inputs.programmedStockText, 0.0);
        final progD = inputs.featureType == FeatureType.hole
            ? nominalMm - 2.0 * stock
            : nominalMm + 2.0 * stock;
        final text = progD.toStringAsFixed(3);
        _setControllerText(_measuredController, text);
        notifier.setMeasuredText(text);
      case _WearActiveParam.aim:
        _setControllerText(_aimController, '50');
        notifier.setAimPercent(50.0);
    }
  }

  void _toggleCurrentWearSign(
    WearInputState inputs,
    WearInputNotifier notifier,
  ) {
    final val = _parseOr(inputs.currentWearText, 0.0);
    if (val == 0) {
      _setControllerText(_currentWearController, '-');
      notifier.setCurrentWearText('-');
      return;
    }
    final flipped = -val;
    final text = flipped.toStringAsFixed(3);
    _setControllerText(_currentWearController, text);
    notifier.setCurrentWearText(text);
  }

  void _applyNewRadiusWear(WearResult result, WearInputNotifier notifier) {
    final nextVal = result.newRadiusWearMm ?? result.radiusWearDeltaMm;
    final text = nextVal.toStringAsFixed(4);
    _setControllerText(_currentWearController, text);
    notifier.setCurrentWearText(text);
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

    final nominalMm = calcState.nominalMm ?? 25.0;
    final holeCode = calcState.holeClass?.designation;
    final shaftCode = calcState.shaftClass?.designation;

    final stock = _parseOr(inputs.programmedStockText, 0.0);
    final progNom = double.tryParse(
      inputs.programmedNominalText.trim().replaceAll(',', '.'),
    );
    final effectiveProgNom = progNom ?? nominalMm;
    final progD = inputs.featureType == FeatureType.hole
        ? effectiveProgNom - 2.0 * stock
        : effectiveProgNom + 2.0 * stock;
    final probedVal = double.tryParse(
      inputs.measuredText.trim().replaceAll(',', '.'),
    );
    final vsProgMm = probedVal != null ? probedVal - progD : null;

    final scrubberValue = switch (_activeParam) {
      _WearActiveParam.probed => probedVal ?? nominalMm,
      _WearActiveParam.stock =>
        _stockMode == _StockInputMode.wallStock ? stock : progD,
      _WearActiveParam.aim => inputs.aimPercent,
    };
    final scrubberUnitStep = switch (_activeParam) {
      _WearActiveParam.probed => 0.001,
      _WearActiveParam.stock => 0.01,
      _WearActiveParam.aim => 5.0,
    };
    final scrubberHint = switch (_activeParam) {
      _WearActiveParam.probed => 'Drag caliper · Measured Ø (±1 µm)',
      _WearActiveParam.stock =>
        _stockMode == _StockInputMode.wallStock
            ? 'Drag caliper · Wall Stock (±0.01 mm)'
            : 'Drag caliper · Prog Ø (±0.01 mm)',
      _WearActiveParam.aim => 'Drag caliper · Target Aim (0–100%)',
    };
    final quickActionLabel = switch (_activeParam) {
      _WearActiveParam.probed => 'Match Prog',
      _WearActiveParam.stock => 'Set 0 (Finish)',
      _WearActiveParam.aim => 'Aim Mid',
    };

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
                    onCopy: result != null
                        ? () => _copySummary(result, computed.toleranceLabel)
                        : null,
                    onToggleTheme: calcNotifier.toggleTheme,
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      IsoSpacing.xxl,
                      IsoSpacing.xxs,
                      IsoSpacing.xxl,
                      12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // STEP 1: Synced Spec Strip (Jump to Fits + Hole/Boss auto-sync)
                        _SpecSyncStrip(
                          toleranceLabel: computed.toleranceLabel,
                          minLimitMm: computed.minLimitMm,
                          maxLimitMm: computed.maxLimitMm,
                          featureType: inputs.featureType,
                          holeLabel: holeCode != null
                              ? 'Hole · $holeCode'
                              : 'Hole',
                          bossLabel: shaftCode != null
                              ? 'Boss · $shaftCode'
                              : 'Boss',
                          onTapSpec: () => ref
                              .read(activeTabProvider.notifier)
                              .select(AppTab.fits),
                          onSelectFeature: (f) {
                            notifier.setSource(ToleranceSource.iso286);
                            notifier.setFeatureType(f);
                          },
                        ),

                        const SizedBox(height: IsoSpacing.md),

                        // STEP 2: 3-Cell Organic Milling Strip (Zero Layout Shift)
                        _MillingParamStrip(
                          activeParam: _activeParam,
                          stockMode: _stockMode,
                          stockController: _stockController,
                          measuredController: _measuredController,
                          aimController: _aimController,
                          stockSubLabel: _stockMode == _StockInputMode.wallStock
                              ? 'Prog Ø${progD.toStringAsFixed(3)}'
                              : 'Stock ${stock.toStringAsFixed(3)}/side',
                          probedSubLabel: vsProgMm != null
                              ? 'vs Prog ${formatSignedWearMicrons(vsProgMm)}'
                              : 'mm',
                          aimSubLabel: result != null
                              ? 'Ø${result.targetDiameterMm.toStringAsFixed(4)}'
                              : '—',
                          onFocusParam: (p) => setState(() => _activeParam = p),
                          onToggleStockMode: () =>
                              _toggleStockMode(inputs, notifier, nominalMm),
                          onStockChanged: (v) => _onStockFieldChanged(
                            v,
                            inputs,
                            notifier,
                            nominalMm,
                          ),
                          onMeasuredChanged: notifier.setMeasuredText,
                          onAimChanged: (v) {
                            final parsed = double.tryParse(v.trim());
                            if (parsed != null) {
                              notifier.setAimPercent(parsed);
                            }
                          },
                        ),

                        const SizedBox(height: IsoSpacing.sm),

                        // Shared Tactile Vernier Caliper Scrubber
                        _WearCaliperScrubber(
                          hint: scrubberHint,
                          quickLabel: quickActionLabel,
                          value: scrubberValue,
                          unitStep: scrubberUnitStep,
                          onHorizontalDragUpdate: (dx) =>
                              _onScrubDelta(dx, inputs, notifier, nominalMm),
                          onDragEnd: () => _dragAccumPx = 0,
                          onQuickTap: () =>
                              _runQuickAction(inputs, notifier, nominalMm),
                        ),

                        if (computed.errorMessage != null) ...[
                          const SizedBox(height: IsoSpacing.xs),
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
                      ],
                    ),
                  ),

                  if (result != null) ...[
                    // STEP 3: Full-Bleed Locked-Scale Band & Expected Finish Visual
                    ToleranceBandBar(
                      result: result,
                      toleranceLabel: computed.toleranceLabel,
                      showHatching: calcState.showHatching,
                      onToggleHatching: calcNotifier.toggleHatching,
                    ),

                    // STEP 4: Final Wear Adjustment Readout
                    _WearReadoutGrid(result: result),

                    // Always-Visible Inline Current R -> New R Bar (Zero Layout Shift)
                    _CurrentWearStrip(
                      result: result,
                      controller: _currentWearController,
                      onChanged: notifier.setCurrentWearText,
                      onToggleSign: () =>
                          _toggleCurrentWearSign(inputs, notifier),
                      onApplyNewR: () => _applyNewRadiusWear(result, notifier),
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
    required this.onCopy,
    required this.onToggleTheme,
  });

  final WearResult? result;
  final ThemeMode themeMode;
  final VoidCallback? onCopy;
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
        18,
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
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
                    const SizedBox(width: 5),
                    Text(badgeText, style: IsoTypography.fitBadge(badgeFg)),
                  ],
                ),
              ),
              const SizedBox(width: IsoSpacing.xs),
              InkWell(
                key: const Key('copy_wear_btn'),
                borderRadius: BorderRadius.circular(IsoRadii.track),
                onTap: onCopy,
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
                    Icons.copy_outlined,
                    size: 14.5,
                    color: onCopy != null
                        ? tokens.textSecondary
                        : tokens.textMuted.withValues(alpha: 0.45),
                  ),
                ),
              ),
              const SizedBox(width: IsoSpacing.xs),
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

class _SpecSyncStrip extends StatelessWidget {
  const _SpecSyncStrip({
    required this.toleranceLabel,
    required this.minLimitMm,
    required this.maxLimitMm,
    required this.featureType,
    required this.holeLabel,
    required this.bossLabel,
    required this.onTapSpec,
    required this.onSelectFeature,
  });

  final String toleranceLabel;
  final double? minLimitMm;
  final double? maxLimitMm;
  final FeatureType featureType;
  final String holeLabel;
  final String bossLabel;
  final VoidCallback onTapSpec;
  final ValueChanged<FeatureType> onSelectFeature;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.button),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  key: const Key('wear_edit_in_fits_btn'),
                  borderRadius: BorderRadius.circular(7),
                  onTap: onTapSpec,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceRecessed,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: tokens.borderHairline),
                    ),
                    child: Text(
                      '$toleranceLabel ›',
                      style: IsoTypography.mono(
                        tokens.accentHole,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                if (minLimitMm != null && maxLimitMm != null) ...[
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      '${minLimitMm!.toStringAsFixed(3)}–${maxLimitMm!.toStringAsFixed(3)}',
                      overflow: TextOverflow.ellipsis,
                      style: IsoTypography.mono(
                        tokens.textSecondary,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: tokens.surfaceRecessed,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: tokens.borderHairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _FeatureChip(
                  chipKey: const Key('wear_feature_hole'),
                  label: holeLabel,
                  active: featureType == FeatureType.hole,
                  onTap: () => onSelectFeature(FeatureType.hole),
                ),
                const SizedBox(width: 2),
                _FeatureChip(
                  chipKey: const Key('wear_feature_boss'),
                  label: bossLabel,
                  active: featureType == FeatureType.boss,
                  onTap: () => onSelectFeature(FeatureType.boss),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({
    required this.chipKey,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final Key chipKey;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return InkWell(
      key: chipKey,
      borderRadius: BorderRadius.circular(7),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: active ? tokens.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: active ? tokens.textPrimary : tokens.textMuted,
          ),
        ),
      ),
    );
  }
}

class _MillingParamStrip extends StatelessWidget {
  const _MillingParamStrip({
    required this.activeParam,
    required this.stockMode,
    required this.stockController,
    required this.measuredController,
    required this.aimController,
    required this.stockSubLabel,
    required this.probedSubLabel,
    required this.aimSubLabel,
    required this.onFocusParam,
    required this.onToggleStockMode,
    required this.onStockChanged,
    required this.onMeasuredChanged,
    required this.onAimChanged,
  });

  final _WearActiveParam activeParam;
  final _StockInputMode stockMode;
  final TextEditingController stockController;
  final TextEditingController measuredController;
  final TextEditingController aimController;
  final String stockSubLabel;
  final String probedSubLabel;
  final String aimSubLabel;
  final ValueChanged<_WearActiveParam> onFocusParam;
  final VoidCallback onToggleStockMode;
  final ValueChanged<String> onStockChanged;
  final ValueChanged<String> onMeasuredChanged;
  final ValueChanged<String> onAimChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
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
            // Cell 1: Wall Stock <-> Prog Ø
            Expanded(
              flex: 12,
              child: _ParamCell(
                cellKey: const Key('wear_cell_stock'),
                fieldKey: const Key('wear_prog_stock_input'),
                label: stockMode == _StockInputMode.wallStock
                    ? 'WALL STOCK'
                    : 'PROG Ø',
                trailingWidget: InkWell(
                  key: const Key('wear_stock_mode_toggle'),
                  borderRadius: BorderRadius.circular(5),
                  onTap: onToggleStockMode,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated,
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(color: tokens.borderHairline),
                    ),
                    child: Text(
                      stockMode == _StockInputMode.wallStock ? '⇄ Ø' : '⇄ Stk',
                      style: IsoTypography.mono(
                        tokens.accentHole,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                controller: stockController,
                subLabel: stockSubLabel,
                active: activeParam == _WearActiveParam.stock,
                accentValue: false,
                onTap: () => onFocusParam(_WearActiveParam.stock),
                onChanged: onStockChanged,
              ),
            ),
            const SizedBox(width: 4),

            // Cell 2: Measured Ø
            Expanded(
              flex: 13,
              child: _ParamCell(
                cellKey: const Key('wear_cell_probed'),
                fieldKey: const Key('wear_measured_input'),
                label: 'MEASURED Ø',
                trailingText: 'mm',
                controller: measuredController,
                subLabel: probedSubLabel,
                active: activeParam == _WearActiveParam.probed,
                accentValue: true,
                onTap: () => onFocusParam(_WearActiveParam.probed),
                onChanged: onMeasuredChanged,
              ),
            ),
            const SizedBox(width: 4),

            // Cell 3: Target Aim (%)
            Expanded(
              flex: 9,
              child: _ParamCell(
                cellKey: const Key('wear_cell_aim'),
                fieldKey: const Key('wear_aim_input'),
                label: 'TARGET',
                trailingText: '%',
                controller: aimController,
                subLabel: aimSubLabel,
                active: activeParam == _WearActiveParam.aim,
                accentValue: false,
                onTap: () => onFocusParam(_WearActiveParam.aim),
                onChanged: onAimChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParamCell extends StatelessWidget {
  const _ParamCell({
    required this.cellKey,
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.subLabel,
    required this.active,
    required this.accentValue,
    required this.onTap,
    required this.onChanged,
    this.trailingText,
    this.trailingWidget,
  });

  final Key cellKey;
  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final String subLabel;
  final bool active;
  final bool accentValue;
  final VoidCallback onTap;
  final ValueChanged<String> onChanged;
  final String? trailingText;
  final Widget? trailingWidget;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return GestureDetector(
      key: cellKey,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: active ? tokens.surfaceRecessed : Colors.transparent,
          borderRadius: BorderRadius.circular(IsoRadii.field),
          border: Border.all(
            color: active ? tokens.accentIndicator : Colors.transparent,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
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
                      letterSpacing: 0.5,
                      color: tokens.textMuted,
                    ),
                  ),
                ),
                if (trailingWidget != null)
                  trailingWidget!
                else if (trailingText != null)
                  Text(
                    trailingText!,
                    style: IsoTypography.mono(tokens.textMuted, fontSize: 9),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            TextField(
              key: fieldKey,
              controller: controller,
              onTap: onTap,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: false,
              ),
              style: IsoTypography.mono(
                accentValue ? tokens.accentHole : tokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
              ),
              onChanged: onChanged,
            ),
            const SizedBox(height: 2),
            Text(
              subLabel,
              overflow: TextOverflow.ellipsis,
              style: IsoTypography.mono(tokens.textMuted, fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _WearCaliperScrubber extends StatelessWidget {
  const _WearCaliperScrubber({
    required this.hint,
    required this.quickLabel,
    required this.value,
    required this.unitStep,
    required this.onHorizontalDragUpdate,
    required this.onDragEnd,
    required this.onQuickTap,
  });

  final String hint;
  final String quickLabel;
  final double value;
  final double unitStep;
  final ValueChanged<double> onHorizontalDragUpdate;
  final VoidCallback onDragEnd;
  final VoidCallback onQuickTap;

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
                  hint,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: tokens.textMuted),
                ),
              ),
              const SizedBox(width: IsoSpacing.sm),
              InkWell(
                key: const Key('wear_caliper_quick_btn'),
                borderRadius: BorderRadius.circular(5),
                onTap: onQuickTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: tokens.borderHairline),
                  ),
                  child: Text(
                    quickLabel,
                    style: IsoTypography.mono(
                      tokens.accentHole,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          key: const Key('wear_caliper_scrubber'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => onHorizontalDragUpdate(d.delta.dx),
          onHorizontalDragEnd: (_) => onDragEnd(),
          child: Container(
            height: 32,
            decoration: BoxDecoration(
              color: tokens.surfaceRecessed,
              borderRadius: BorderRadius.circular(IsoRadii.track),
              border: Border.all(color: tokens.borderHairline),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(IsoRadii.track),
              child: CustomPaint(
                painter: _CaliperRulerPainter(
                  value: value,
                  unitStep: unitStep,
                  tokens: tokens,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CaliperRulerPainter extends CustomPainter {
  const _CaliperRulerPainter({
    required this.value,
    required this.unitStep,
    required this.tokens,
  });

  final double value;
  final double unitStep;
  final IsoThemeTokens tokens;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const pxPerStep = 10.0;
    final stepsCount = value / unitStep;
    final frac = stepsCount - stepsCount.floorToDouble();
    final baseIdx = stepsCount.floor();

    final minorPaint = Paint()
      ..color = tokens.rulerTick
      ..strokeWidth = 1.0;
    final majorPaint = Paint()
      ..color = tokens.rulerMajor
      ..strokeWidth = 1.3;

    for (int i = -24; i <= 24; i++) {
      final idx = baseIdx + i;
      final x = cx + (i - frac) * pxPerStep;
      if (x < 0 || x > size.width) continue;
      final isMajor = idx % 5 == 0;
      final h = isMajor ? 14.0 : 7.0;
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x, size.height - h),
        isMajor ? majorPaint : minorPaint,
      );
    }

    // Center indicator needle
    canvas.drawLine(
      Offset(cx, 0),
      Offset(cx, size.height),
      Paint()
        ..color = tokens.accentIndicator
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _CaliperRulerPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.unitStep != unitStep ||
      oldDelegate.tokens != tokens;
}

class _WearReadoutGrid extends StatelessWidget {
  const _WearReadoutGrid({required this.result});

  final WearResult result;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final isScrap = result.status == MeasurementStatus.outOfSpec;
    final wearColor = isScrap
        ? tokens.fitInterference
        : switch (result.direction) {
            WearDirection.onTarget => tokens.fitClearance,
            WearDirection.cutMore => tokens.accentHole,
            WearDirection.cutLess => tokens.fitTransition,
          };
    final dirLabel = isScrap
        ? 'Next Part'
        : switch (result.direction) {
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
                      fontSize: 11,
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
                      fontSize: 11,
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

class _CurrentWearStrip extends StatelessWidget {
  const _CurrentWearStrip({
    required this.result,
    required this.controller,
    required this.onChanged,
    required this.onToggleSign,
    required this.onApplyNewR,
  });

  final WearResult result;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onToggleSign;
  final VoidCallback onApplyNewR;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final hasCurr = result.newRadiusWearMm != null;
    final newRValue = result.newRadiusWearMm ?? result.radiusWearDeltaMm;
    final accentColor = switch (result.direction) {
      WearDirection.onTarget => tokens.fitClearance,
      WearDirection.cutMore => tokens.accentHole,
      WearDirection.cutLess => tokens.fitTransition,
    };

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.borderHairline)),
      ),
      padding: const EdgeInsets.fromLTRB(
        IsoSpacing.xxl,
        10,
        IsoSpacing.xxl,
        14,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Current R input with mobile-friendly +/- sign toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              color: tokens.surfaceRecessed,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: tokens.borderHairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'CUR R',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(width: 5),
                InkWell(
                  key: const Key('wear_sign_toggle_btn'),
                  borderRadius: BorderRadius.circular(4),
                  onTap: onToggleSign,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: tokens.borderHairline),
                    ),
                    child: Text(
                      '+/−',
                      style: IsoTypography.mono(
                        tokens.textSecondary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                SizedBox(
                  width: 58,
                  child: TextField(
                    key: const Key('wear_current_input'),
                    controller: controller,
                    textAlign: TextAlign.right,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    style: IsoTypography.mono(
                      tokens.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      border: InputBorder.none,
                      hintText: '0.000',
                      hintStyle: IsoTypography.mono(
                        tokens.textMuted,
                        fontSize: 12.5,
                      ),
                    ),
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Elevated New R Pill + 1-tap Apply
          Flexible(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: hasCurr
                          ? tokens.surfaceElevated
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: hasCurr ? accentColor : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      'New R: ${formatSignedWearMm(newRValue)} mm',
                      key: const Key('wear_new_radius_value'),
                      overflow: TextOverflow.ellipsis,
                      style: IsoTypography.mono(
                        hasCurr ? accentColor : tokens.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                InkWell(
                  key: const Key('wear_apply_new_r_btn'),
                  borderRadius: BorderRadius.circular(6),
                  onTap: onApplyNewR,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: tokens.borderHairline),
                    ),
                    child: Text(
                      'Apply',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: tokens.accentHole,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
