import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/threads/threads.dart';
import '../../state/calculator_providers.dart';
import '../../state/thread_providers.dart';
import '../theme/iso_theme_tokens.dart';
import '../widgets/thread_profile_diagram.dart';

enum _ThreadSpecTab { geometry, clearance, core }

/// Unified offline shop-floor reference for ISO Metric, BSPP/BSPT, NPT, and
/// UNC/UNF thread standards featuring always-visible magnetic spinners, zero
/// layout shift, zero parameter duplication, and strictly norm-sourced data.
class ThreadStandardsScreen extends ConsumerStatefulWidget {
  const ThreadStandardsScreen({super.key});

  @override
  ConsumerState<ThreadStandardsScreen> createState() =>
      _ThreadStandardsScreenState();
}

class _ThreadStandardsScreenState extends ConsumerState<ThreadStandardsScreen> {
  late final FixedExtentScrollController _familyController;
  late final FixedExtentScrollController _threadController;

  bool _useFormTap = false;
  _ThreadSpecTab _specTab = _ThreadSpecTab.geometry;
  bool _syncingWheel = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(threadStandardsProvider);
    final famIdx = ThreadFamily.values.indexOf(initial.selectedFamily);
    final threadIdx = initial.selectedThread != null
        ? initial.filteredThreads.indexOf(initial.selectedThread!)
        : 0;
    _familyController = FixedExtentScrollController(
      initialItem: famIdx < 0 ? 0 : famIdx,
    );
    _threadController = FixedExtentScrollController(
      initialItem: threadIdx < 0 ? 0 : threadIdx,
    );
  }

  @override
  void dispose() {
    _familyController.dispose();
    _threadController.dispose();
    super.dispose();
  }

  void _syncWheelToIndex(FixedExtentScrollController controller, int index) {
    if (!controller.hasClients || index < 0) return;
    if (controller.selectedItem == index) return;
    _syncingWheel = true;
    controller.jumpToItem(index);
    _syncingWheel = false;
  }

  Future<void> _copySummary(ThreadSpec spec) async {
    final summary = ThreadCatalog.formatSummary(spec);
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
    final state = ref.watch(threadStandardsProvider);
    final notifier = ref.read(threadStandardsProvider.notifier);
    final calcState = ref.watch(calculatorProvider);
    final calcNotifier = ref.read(calculatorProvider.notifier);
    final tokens = context.isoTokens;
    final selected = state.selectedThread;
    final activeFormTap = _useFormTap && selected?.formTapRange != null;

    final famIdx = ThreadFamily.values.indexOf(state.selectedFamily);
    final threadIdx = selected != null
        ? state.filteredThreads.indexOf(selected)
        : 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncWheelToIndex(_familyController, famIdx);
      _syncWheelToIndex(_threadController, threadIdx < 0 ? 0 : threadIdx);
    });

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
                  _ThreadHeader(
                    family: state.selectedFamily,
                    themeMode: calcState.themeMode,
                    onCopy: selected != null
                        ? () => _copySummary(selected)
                        : null,
                    onToggleTheme: calcNotifier.toggleTheme,
                  ),

                  // Always-Visible Magnetic Spinner Deck + Cut/Form Strategy Toggle
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      IsoSpacing.xxl,
                      IsoSpacing.xxs,
                      IsoSpacing.xxl,
                      14,
                    ),
                    child: _ThreadSpinnerDeck(
                      familyController: _familyController,
                      threadController: _threadController,
                      selectedFamily: state.selectedFamily,
                      threads: state.filteredThreads,
                      selectedThread: selected,
                      useFormTap: activeFormTap,
                      canUseFormTap: selected?.formTapRange != null,
                      onFamilyIndexChanged: (idx) {
                        if (_syncingWheel) return;
                        final next = ThreadFamily.values[idx];
                        if (next != state.selectedFamily) {
                          notifier.selectFamily(next);
                        }
                      },
                      onThreadIndexChanged: (idx) {
                        if (_syncingWheel) return;
                        if (idx >= 0 && idx < state.filteredThreads.length) {
                          final next = state.filteredThreads[idx];
                          if (next != selected) {
                            notifier.selectThread(next);
                          }
                        }
                      },
                      onTapFamilyItem: (idx) {
                        _familyController.animateToItem(
                          idx,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                        );
                        notifier.selectFamily(ThreadFamily.values[idx]);
                      },
                      onTapThreadItem: (idx) {
                        _threadController.animateToItem(
                          idx,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                        );
                        notifier.selectThread(state.filteredThreads[idx]);
                      },
                      onSelectStrategy: (form) {
                        if (form && selected?.formTapRange == null) return;
                        setState(() => _useFormTap = form);
                      },
                    ),
                  ),

                  if (selected != null) ...[
                    // Full-Bleed Open-Air Technical Thread Cross-Section Diagram
                    ThreadProfileDiagram(
                      spec: selected,
                      useFormTap: activeFormTap,
                      showHatching: calcState.showHatching,
                      onToggleHatching: calcNotifier.toggleHatching,
                    ),

                    // At-a-Glance Two-Column Hairline Readout (Zero Duplication)
                    _ThreadReadoutGrid(
                      spec: selected,
                      useFormTap: activeFormTap,
                    ),

                    // Fixed-Height In-Depth ISO Norm Tabs
                    _ThreadSpecTabsSection(
                      spec: selected,
                      activeTab: _specTab,
                      onTabChanged: (tab) => setState(() => _specTab = tab),
                    ),
                    const SizedBox(height: IsoSpacing.md),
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

class _ThreadHeader extends StatelessWidget {
  const _ThreadHeader({
    required this.family,
    required this.themeMode,
    required this.onCopy,
    required this.onToggleTheme,
  });

  final ThreadFamily family;
  final ThemeMode themeMode;
  final VoidCallback? onCopy;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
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
              'THREADS',
              overflow: TextOverflow.ellipsis,
              style: IsoTypography.brandTag(tokens.textMuted),
            ),
          ),
          const SizedBox(width: IsoSpacing.sm),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.surfaceElevated,
                  borderRadius: BorderRadius.circular(IsoRadii.badge),
                  border: Border.all(color: tokens.borderHairline),
                ),
                child: Text(
                  family.standard,
                  style: IsoTypography.fitBadge(tokens.accentHole),
                ),
              ),
              const SizedBox(width: IsoSpacing.xs),
              InkWell(
                key: const Key('copy_thread_btn'),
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

class _ThreadSpinnerDeck extends StatelessWidget {
  const _ThreadSpinnerDeck({
    required this.familyController,
    required this.threadController,
    required this.selectedFamily,
    required this.threads,
    required this.selectedThread,
    required this.useFormTap,
    required this.canUseFormTap,
    required this.onFamilyIndexChanged,
    required this.onThreadIndexChanged,
    required this.onTapFamilyItem,
    required this.onTapThreadItem,
    required this.onSelectStrategy,
  });

  final FixedExtentScrollController familyController;
  final FixedExtentScrollController threadController;
  final ThreadFamily selectedFamily;
  final List<ThreadSpec> threads;
  final ThreadSpec? selectedThread;
  final bool useFormTap;
  final bool canUseFormTap;
  final ValueChanged<int> onFamilyIndexChanged;
  final ValueChanged<int> onThreadIndexChanged;
  final ValueChanged<int> onTapFamilyItem;
  final ValueChanged<int> onTapThreadItem;
  final ValueChanged<bool> onSelectStrategy;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.pill),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Compact Strategy Toggle (Cut Tap | Form Tap) — zero wasted 3rd drum
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'STRATEGY',
                style: IsoTypography.fieldLabel(tokens.textMuted),
              ),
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
                    _StrategyPill(
                      pillKey: const Key('thread_strategy_cut'),
                      label: 'Cut Tap',
                      active: !useFormTap,
                      enabled: true,
                      onTap: () => onSelectStrategy(false),
                    ),
                    const SizedBox(width: 2),
                    _StrategyPill(
                      pillKey: const Key('thread_strategy_form'),
                      label: canUseFormTap ? 'Form Tap' : 'Cut Only',
                      active: useFormTap,
                      enabled: canUseFormTap,
                      onTap: () => onSelectStrategy(true),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 2-Column Magnetic Drum Spinners (Family 44% | Thread 56%)
          Stack(
            alignment: Alignment.center,
            children: [
              // Centered magnetic selection band
              Positioned(
                left: 0,
                right: 0,
                top: 60,
                child: IgnorePointer(
                  child: Container(
                    height: 34,
                    decoration: BoxDecoration(
                      color: tokens.surfaceRecessed,
                      borderRadius: BorderRadius.circular(IsoRadii.track),
                      border: Border.all(color: tokens.borderStrong),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    flex: 44,
                    child: Column(
                      children: [
                        Text(
                          'FAMILY',
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                        const SizedBox(height: 4),
                        _DrumWheel(
                          wheelKey: const Key('thread_family_wheel'),
                          controller: familyController,
                          itemCount: ThreadFamily.values.length,
                          onSelectedItemChanged: onFamilyIndexChanged,
                          itemBuilder: (idx) {
                            final family = ThreadFamily.values[idx];
                            final active = family == selectedFamily;
                            return GestureDetector(
                              key: Key('thread_family_${family.code}'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onTapFamilyItem(idx),
                              child: Center(
                                child: Text(
                                  family.shortLabel,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: active ? 14 : 12.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: active
                                        ? tokens.textPrimary
                                        : tokens.textMuted,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    flex: 56,
                    child: Column(
                      children: [
                        Text(
                          'THREAD',
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                        const SizedBox(height: 4),
                        _DrumWheel(
                          wheelKey: const Key('thread_size_wheel'),
                          controller: threadController,
                          itemCount: threads.length,
                          onSelectedItemChanged: onThreadIndexChanged,
                          itemBuilder: (idx) {
                            final spec = threads[idx];
                            final active = spec == selectedThread;
                            return GestureDetector(
                              key: Key('thread_item_${spec.designation}'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onTapThreadItem(idx),
                              child: Center(
                                child: Text(
                                  spec.designation,
                                  overflow: TextOverflow.ellipsis,
                                  style: IsoTypography.mono(
                                    active
                                        ? tokens.accentHole
                                        : tokens.textMuted,
                                    fontSize: active ? 15 : 12.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StrategyPill extends StatelessWidget {
  const _StrategyPill({
    required this.pillKey,
    required this.label,
    required this.active,
    required this.enabled,
    required this.onTap,
  });

  final Key pillKey;
  final String label;
  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return InkWell(
      key: pillKey,
      borderRadius: BorderRadius.circular(7),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: active ? tokens.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: !enabled
                ? tokens.textMuted.withValues(alpha: 0.45)
                : (active ? tokens.accentHole : tokens.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _DrumWheel extends StatelessWidget {
  const _DrumWheel({
    required this.wheelKey,
    required this.controller,
    required this.itemCount,
    required this.onSelectedItemChanged,
    required this.itemBuilder,
  });

  final Key wheelKey;
  final FixedExtentScrollController controller;
  final int itemCount;
  final ValueChanged<int> onSelectedItemChanged;
  final Widget Function(int index) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 120,
      child: ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black,
            Colors.black,
            Colors.transparent,
          ],
          stops: [0.0, 0.25, 0.75, 1.0],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ListWheelScrollView.useDelegate(
          key: wheelKey,
          controller: controller,
          itemExtent: 34,
          perspective: 0.002,
          diameterRatio: 2.0,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: onSelectedItemChanged,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: itemCount,
            builder: (context, index) => itemBuilder(index),
          ),
        ),
      ),
    );
  }
}

class _ThreadReadoutGrid extends StatelessWidget {
  const _ThreadReadoutGrid({required this.spec, required this.useFormTap});

  final ThreadSpec spec;
  final bool useFormTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final activeRange = (useFormTap && spec.formTapRange != null)
        ? spec.formTapRange!
        : spec.cutTapRange;
    final normTag = useFormTap
        ? 'DIN 2174'
        : spec.family.standard.split(' ').first;

    return IntrinsicHeight(
      key: const Key('thread_detail_card'),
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
                          useFormTap ? 'FORM PREDRILL' : 'CUT PREDRILL',
                          overflow: TextOverflow.ellipsis,
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        normTag,
                        style: IsoTypography.mono(
                          tokens.textMuted,
                          fontSize: 9.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ø${formatThreadMm(activeRange.recommendedMm)}',
                    style: IsoTypography.camValue(tokens.accentHole),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatThreadMm(activeRange.minMm)} – ${formatThreadMm(activeRange.maxMm)} mm',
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
                          'PITCH',
                          overflow: TextOverflow.ellipsis,
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                      ),
                      Text(
                        spec.tpi != null
                            ? '${formatThreadMm(spec.tpi!)} TPI'
                            : '${spec.flankAngleDeg}°',
                        style: IsoTypography.mono(
                          tokens.textMuted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatThreadMm(spec.pitchMm)} mm',
                    style: IsoTypography.camValue(tokens.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Major d = ${formatThreadMm(spec.majorDiameterMm)} mm',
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

class _ThreadSpecTabsSection extends StatelessWidget {
  const _ThreadSpecTabsSection({
    required this.spec,
    required this.activeTab,
    required this.onTabChanged,
  });

  final ThreadSpec spec;
  final _ThreadSpecTab activeTab;
  final ValueChanged<_ThreadSpecTab> onTabChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.borderHairline)),
      ),
      padding: const EdgeInsets.fromLTRB(
        IsoSpacing.xxl,
        IsoSpacing.md,
        IsoSpacing.xxl,
        IsoSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: tokens.surfaceRecessed,
              borderRadius: BorderRadius.circular(IsoRadii.track),
              border: Border.all(color: tokens.borderHairline),
            ),
            child: Row(
              children: [
                _SpecTabButton(
                  tabKey: const Key('thread_spec_tab_geom'),
                  label: 'ISO Geometry',
                  active: activeTab == _ThreadSpecTab.geometry,
                  onTap: () => onTabChanged(_ThreadSpecTab.geometry),
                ),
                _SpecTabButton(
                  tabKey: const Key('thread_spec_tab_clr'),
                  label: 'Clearance',
                  active: activeTab == _ThreadSpecTab.clearance,
                  onTap: () => onTabChanged(_ThreadSpecTab.clearance),
                ),
                _SpecTabButton(
                  tabKey: const Key('thread_spec_tab_core'),
                  label: 'Core Limits',
                  active: activeTab == _ThreadSpecTab.core,
                  onTap: () => onTabChanged(_ThreadSpecTab.core),
                ),
              ],
            ),
          ),
          const SizedBox(height: IsoSpacing.md),
          // Fixed-height body prevents any vertical layout shift across tabs.
          SizedBox(
            height: 82,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (activeTab == _ThreadSpecTab.geometry)
                  ..._buildGeometryRows(),
                if (activeTab == _ThreadSpecTab.clearance)
                  ..._buildClearanceRows(tokens),
                if (activeTab == _ThreadSpecTab.core) ..._buildCoreRows(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGeometryRows() {
    final tolSuffix = spec.toleranceClass != null
        ? ' (${spec.toleranceClass})'
        : '';
    return [
      _SpecRow(
        label: 'Pitch Diameter (D₂)$tolSuffix',
        value: spec.pitchDiameterRange != null
            ? '${formatThreadMm(spec.pitchDiameterRange!.minMm)} – '
                  '${formatThreadMm(spec.pitchDiameterRange!.maxMm)} mm'
            : '${formatThreadMm(spec.pitchDiameterMm)} mm',
      ),
      _SpecRow(
        label: 'Minor Diameter (D₁)',
        value:
            '${formatThreadMm(spec.cutTapRange.minMm)} – '
            '${formatThreadMm(spec.cutTapRange.maxMm)} mm',
      ),
      _SpecRow(
        label: 'Profile / Taper',
        value:
            '${spec.flankAngleDeg}° · '
            '${spec.isTapered ? 'Taper ${spec.taperRatio}' : 'Parallel'}',
      ),
    ];
  }

  List<Widget> _buildClearanceRows(IsoThemeTokens tokens) {
    final clr = spec.clearance;
    final cb = spec.counterbore;
    return [
      if (clr != null)
        Container(
          decoration: BoxDecoration(
            color: tokens.surfaceRecessed,
            borderRadius: BorderRadius.circular(IsoRadii.track),
            border: Border.all(color: tokens.borderHairline),
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                _ClearanceCell(
                  label: 'FINE',
                  value: clr.fineMm != null
                      ? 'Ø${formatThreadMm(clr.fineMm!)}'
                      : '—',
                ),
                Container(width: 1, color: tokens.borderHairline),
                _ClearanceCell(
                  label: 'MEDIUM',
                  value: 'Ø${formatThreadMm(clr.mediumMm)}',
                  emphasized: true,
                ),
                Container(width: 1, color: tokens.borderHairline),
                _ClearanceCell(
                  label: 'COARSE',
                  value: clr.coarseMm != null
                      ? 'Ø${formatThreadMm(clr.coarseMm!)}'
                      : '—',
                ),
              ],
            ),
          ),
        )
      else
        _SpecRow(
          label: 'ISO 273 Clearance Holes',
          value: spec.isTapered
              ? 'N/A (tapered pipe)'
              : 'No norm data available',
          muted: true,
        ),
      if (cb != null) ...[
        const SizedBox(height: 6),
        _SpecRow(
          label: 'SHCS Counterbore (DIN 974-1)',
          value:
              'Ø${formatThreadMm(cb.diameterMm)} × ${formatThreadMm(cb.depthMm)} mm',
        ),
      ],
    ];
  }

  List<Widget> _buildCoreRows() {
    final form = spec.formTapRange;
    return [
      _SpecRow(
        label: 'Cut Tap Core',
        value:
            'Ø${formatThreadMm(spec.cutTapRange.recommendedMm)} '
            '(${formatThreadMm(spec.cutTapRange.minMm)}–'
            '${formatThreadMm(spec.cutTapRange.maxMm)})',
      ),
      if (form != null)
        _SpecRow(
          rowKey: const Key('thread_form_tap_card'),
          label: 'Form Tap Core (DIN 2174)',
          value:
              'Ø${formatThreadMm(form.recommendedMm)} '
              '(${formatThreadMm(form.minMm)}–${formatThreadMm(form.maxMm)})',
          highlight: true,
        )
      else
        const _SpecRow(
          label: 'Form Tap Core (DIN 2174)',
          value: 'Cut tap only',
          muted: true,
        ),
    ];
  }
}

class _SpecTabButton extends StatelessWidget {
  const _SpecTabButton({
    required this.tabKey,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final Key tabKey;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Expanded(
      child: InkWell(
        key: tabKey,
        borderRadius: BorderRadius.circular(IsoRadii.chip),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? tokens.surfaceElevated : Colors.transparent,
            borderRadius: BorderRadius.circular(IsoRadii.chip),
          ),
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: active ? tokens.textPrimary : tokens.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({
    this.rowKey,
    required this.label,
    required this.value,
    this.highlight = false,
    this.muted = false,
  });

  final Key? rowKey;
  final String label;
  final String value;
  final bool highlight;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final valColor = highlight
        ? tokens.accentHole
        : (muted ? tokens.textMuted : tokens.textPrimary);
    return Padding(
      key: rowKey,
      padding: const EdgeInsets.only(bottom: 5),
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
            style: IsoTypography.mono(
              valColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClearanceCell extends StatelessWidget {
  const _ClearanceCell({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 0.7,
                color: tokens.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: IsoTypography.mono(
                emphasized ? tokens.textPrimary : tokens.textSecondary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
