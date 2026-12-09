import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/iso286/iso286.dart';
import '../../domain/wear/wear.dart';
import '../../state/app_shell_providers.dart';
import '../../state/calculator_providers.dart';
import '../../state/calculator_state.dart';
import '../../state/wear_providers.dart';
import '../theme/iso_theme_tokens.dart';
import '../widgets/class_picker_panel.dart';
import '../widgets/fit_readout_grid.dart';
import '../widgets/vernier_scrubber.dart';
import '../widgets/visual_fit_diagram.dart';

/// Single-screen ISO 286 Limits & Fits calculator implementing the approved
/// Gate 2 minimal layout (`06_approved_minimal_fit.html`).
class CalculatorScreen extends ConsumerStatefulWidget {
  const CalculatorScreen({super.key});

  @override
  ConsumerState<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends ConsumerState<CalculatorScreen> {
  late final TextEditingController _nominalController;
  late final FocusNode _nominalFocusNode;

  @override
  void initState() {
    super.initState();
    final initialText = ref.read(calculatorProvider).nominalInputText;
    _nominalController = TextEditingController(text: initialText);
    _nominalFocusNode = FocusNode()..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nominalController.dispose();
    _nominalFocusNode.dispose();
    super.dispose();
  }

  Future<void> _copySummary(FitResult fitResult) async {
    final summary = formatFitSummary(fitResult);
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
    final state = ref.watch(calculatorProvider);
    final notifier = ref.read(calculatorProvider.notifier);
    final tokens = context.isoTokens;

    if (_nominalController.text != state.nominalInputText) {
      _nominalController.value = TextEditingValue(
        text: state.nominalInputText,
        selection: TextSelection.collapsed(
          offset: state.nominalInputText.length,
        ),
      );
    }

    final validFit = state.validFit;
    final scrubberNominal = (state.nominalMm ?? 25.0).clamp(0.5, 500.0);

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
                  _CalculatorHeader(
                    fitResult: validFit,
                    themeMode: state.themeMode,
                    onCopy: validFit != null
                        ? () => _copySummary(validFit)
                        : null,
                    onToggleTheme: notifier.toggleTheme,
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
                        _CalloutPill(
                          nominalController: _nominalController,
                          nominalFocusNode: _nominalFocusNode,
                          hasError: state.hasError,
                          holeLabel: state.holeClass?.designation ?? 'None',
                          shaftLabel: state.shaftClass?.designation ?? 'None',
                          holeActive: state.activePicker == ActivePicker.hole,
                          shaftActive: state.activePicker == ActivePicker.shaft,
                          holeMuted: state.holeClass == null,
                          shaftMuted: state.shaftClass == null,
                          onNominalChanged: notifier.setNominalText,
                          onTapHole: () =>
                              notifier.togglePicker(ActivePicker.hole),
                          onTapShaft: () =>
                              notifier.togglePicker(ActivePicker.shaft),
                        ),
                        if (state.validationError != null) ...[
                          const SizedBox(height: IsoSpacing.sm),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(
                              state.validationError!,
                              key: const Key('validation_error_text'),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: tokens.fitInterference,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: IsoSpacing.md),
                        VernierScrubber(
                          nominalMm: scrubberNominal,
                          stepLabel: validFit?.primaryStep.label,
                          onChanged: notifier.setNominalFromScrubber,
                        ),
                        if (state.activePicker != null) ...[
                          const SizedBox(height: IsoSpacing.md),
                          ClassPickerPanel(
                            mode: state.activePicker!,
                            holeClass: state.holeClass,
                            shaftClass: state.shaftClass,
                            canClearActive:
                                state.activePicker == ActivePicker.hole
                                ? state.shaftClass != null
                                : state.holeClass != null,
                            onSelectHole: notifier.setHoleClass,
                            onSelectShaft: notifier.setShaftClass,
                            onDone: () => notifier.togglePicker(null),
                          ),
                        ],
                      ],
                    ),
                  ),
                  VisualFitDiagram(
                    key: const Key('visual_fit_diagram'),
                    fitResult: validFit,
                    showHatching: state.showHatching,
                    onToggleHatching: notifier.toggleHatching,
                  ),
                  FitReadoutGrid(
                    fitResult: validFit,
                    holeClass: state.holeClass,
                    shaftClass: state.shaftClass,
                    onTapHole: () => notifier.togglePicker(ActivePicker.hole),
                    onTapShaft: () => notifier.togglePicker(ActivePicker.shaft),
                    onOpenWearHole: () {
                      final wearNotifier = ref.read(wearInputProvider.notifier);
                      wearNotifier.setSource(ToleranceSource.iso286);
                      wearNotifier.setFeatureType(FeatureType.hole);
                      ref.read(activeTabProvider.notifier).select(AppTab.wear);
                    },
                    onOpenWearShaft: () {
                      final wearNotifier = ref.read(wearInputProvider.notifier);
                      wearNotifier.setSource(ToleranceSource.iso286);
                      wearNotifier.setFeatureType(FeatureType.boss);
                      ref.read(activeTabProvider.notifier).select(AppTab.wear);
                    },
                  ),
                  const SizedBox(height: IsoSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CalculatorHeader extends StatelessWidget {
  const _CalculatorHeader({
    required this.fitResult,
    required this.themeMode,
    required this.onCopy,
    required this.onToggleTheme,
  });

  final FitResult? fitResult;
  final ThemeMode themeMode;
  final VoidCallback? onCopy;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final combined = fitResult?.combinedFit;

    final String badgeText;
    final Color badgeBg;
    final Color badgeFg;

    if (combined != null) {
      switch (combined.fitType) {
        case FitType.clearance:
          badgeText = 'Clearance';
          badgeBg = tokens.fitClearanceBg;
          badgeFg = tokens.fitClearance;
        case FitType.transition:
          badgeText = 'Transition';
          badgeBg = tokens.fitTransitionBg;
          badgeFg = tokens.fitTransition;
        case FitType.interference:
          badgeText = 'Interference';
          badgeBg = tokens.fitInterferenceBg;
          badgeFg = tokens.fitInterference;
      }
    } else if (fitResult?.hole != null) {
      badgeText = 'Hole Only';
      badgeBg = tokens.surfaceElevated;
      badgeFg = tokens.accentHole;
    } else if (fitResult?.shaft != null) {
      badgeText = 'Shaft Only';
      badgeBg = tokens.surfaceElevated;
      badgeFg = tokens.textPrimary;
    } else {
      badgeText = 'Invalid';
      badgeBg = tokens.fitInterferenceBg;
      badgeFg = tokens.fitInterference;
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
          Text('ISO 286-2', style: IsoTypography.brandTag(tokens.textMuted)),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                key: const Key('fit_classification_badge'),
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
              const SizedBox(width: IsoSpacing.xs),
              InkWell(
                key: const Key('copy_result_btn'),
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
                key: const Key('theme_toggle_btn'),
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

class _CalloutPill extends StatelessWidget {
  const _CalloutPill({
    required this.nominalController,
    required this.nominalFocusNode,
    required this.hasError,
    required this.holeLabel,
    required this.shaftLabel,
    required this.holeActive,
    required this.shaftActive,
    required this.holeMuted,
    required this.shaftMuted,
    required this.onNominalChanged,
    required this.onTapHole,
    required this.onTapShaft,
  });

  final TextEditingController nominalController;
  final FocusNode nominalFocusNode;
  final bool hasError;
  final String holeLabel;
  final String shaftLabel;
  final bool holeActive;
  final bool shaftActive;
  final bool holeMuted;
  final bool shaftMuted;
  final ValueChanged<String> onNominalChanged;
  final VoidCallback onTapHole;
  final VoidCallback onTapShaft;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;

    final Color nomBorderColor;
    if (hasError) {
      nomBorderColor = tokens.fitInterference;
    } else if (nominalFocusNode.hasFocus) {
      nomBorderColor = tokens.accentIndicator;
    } else {
      nomBorderColor = Colors.transparent;
    }

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.pill),
        border: Border.all(color: tokens.borderHairline),
      ),
      padding: const EdgeInsets.all(IsoSpacing.xs),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tokens.surfaceRecessed,
                  borderRadius: BorderRadius.circular(IsoRadii.field),
                  border: Border.all(color: nomBorderColor),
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
                            'NOMINAL',
                            overflow: TextOverflow.ellipsis,
                            style: IsoTypography.fieldLabel(tokens.textMuted),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'mm',
                          style: IsoTypography.mono(
                            tokens.textMuted,
                            fontSize: 10,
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
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: tokens.textMuted,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: TextField(
                            key: const Key('nominal_input'),
                            controller: nominalController,
                            focusNode: nominalFocusNode,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: IsoTypography.nominalInput(
                              tokens.textPrimary,
                            ),
                            decoration: const InputDecoration(
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                              border: InputBorder.none,
                            ),
                            onChanged: onNominalChanged,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: IsoSpacing.xxs),
            Expanded(
              flex: 4,
              child: _ClassTriggerButton(
                key: const Key('hole_selector'),
                label: 'HOLE',
                value: holeLabel,
                valueColor: holeMuted ? tokens.textMuted : tokens.accentHole,
                active: holeActive,
                onTap: onTapHole,
              ),
            ),
            const SizedBox(width: IsoSpacing.xxs),
            Expanded(
              flex: 4,
              child: _ClassTriggerButton(
                key: const Key('shaft_selector'),
                label: 'SHAFT',
                value: shaftLabel,
                valueColor: shaftMuted ? tokens.textMuted : tokens.textPrimary,
                active: shaftActive,
                onTap: onTapShaft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClassTriggerButton extends StatelessWidget {
  const _ClassTriggerButton({
    super.key,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;

    return InkWell(
      borderRadius: BorderRadius.circular(IsoRadii.field),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
            Text(label, style: IsoTypography.fieldLabel(tokens.textMuted)),
            const SizedBox(height: 2),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    style: IsoTypography.classTrigger(valueColor),
                  ),
                ),
                Text(
                  '▾',
                  style: TextStyle(
                    fontSize: 10,
                    color: valueColor.withValues(alpha: 0.55),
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
