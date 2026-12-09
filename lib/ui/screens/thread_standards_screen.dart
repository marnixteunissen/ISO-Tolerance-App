import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/threads/threads.dart';
import '../../state/calculator_providers.dart';
import '../../state/thread_providers.dart';
import '../theme/iso_theme_tokens.dart';
import '../widgets/thread_profile_diagram.dart';

enum _ThreadDrawer { family, thread }

enum _ThreadSpecTab { prep, geometry, clearance }

/// Unified offline shop-floor reference for ISO Metric, BSPP/BSPT, NPT, and
/// UNC/UNF thread standards matching `design/mockups/08_unified_thread_standards.html`.
class ThreadStandardsScreen extends ConsumerStatefulWidget {
  const ThreadStandardsScreen({super.key});

  @override
  ConsumerState<ThreadStandardsScreen> createState() =>
      _ThreadStandardsScreenState();
}

class _ThreadStandardsScreenState extends ConsumerState<ThreadStandardsScreen> {
  late final TextEditingController _searchController;
  _ThreadDrawer? _openDrawer;
  bool _useFormTap = false;
  _ThreadSpecTab _specTab = _ThreadSpecTab.prep;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(threadStandardsProvider).searchQuery,
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleDrawer(_ThreadDrawer? drawer) {
    setState(() {
      _openDrawer = _openDrawer == drawer ? null : drawer;
    });
  }

  void _toggleTapMode(ThreadSpec? selected) {
    if (selected == null || selected.formTapRange == null) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Form / roll tap not applicable for pipe threads.'),
          duration: Duration(milliseconds: 1800),
        ),
      );
      return;
    }
    setState(() => _useFormTap = !_useFormTap);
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
                        // Hero Floating Callout Pill (Family | Thread | Tap)
                        _ThreadCalloutPill(
                          familyLabel: state.selectedFamily.shortLabel,
                          threadLabel: selected?.designation ?? 'None',
                          toleranceTag: selected?.toleranceClass,
                          useFormTap: activeFormTap,
                          canUseFormTap: selected?.formTapRange != null,
                          familyActive: _openDrawer == _ThreadDrawer.family,
                          threadActive: _openDrawer == _ThreadDrawer.thread,
                          onTapFamily: () =>
                              _toggleDrawer(_ThreadDrawer.family),
                          onTapThread: () =>
                              _toggleDrawer(_ThreadDrawer.thread),
                          onTapMode: () => _toggleTapMode(selected),
                        ),

                        // Inline Family Drawer
                        if (_openDrawer == _ThreadDrawer.family) ...[
                          const SizedBox(height: IsoSpacing.md),
                          _FamilyDrawerPanel(
                            selected: state.selectedFamily,
                            onSelect: (family) {
                              notifier.selectFamily(family);
                              _toggleDrawer(null);
                            },
                            onDone: () => _toggleDrawer(null),
                          ),
                        ],

                        // Inline Searchable Thread Picker Drawer
                        if (_openDrawer == _ThreadDrawer.thread) ...[
                          const SizedBox(height: IsoSpacing.md),
                          _ThreadPickerDrawerPanel(
                            searchController: _searchController,
                            hasSearchText: state.searchQuery.isNotEmpty,
                            threads: state.filteredThreads,
                            selected: selected,
                            onSearchChanged: notifier.setSearchQuery,
                            onClearSearch: () {
                              _searchController.clear();
                              notifier.setSearchQuery('');
                            },
                            onSelect: (spec) {
                              notifier.selectThread(spec);
                              _toggleDrawer(null);
                            },
                            onDone: () => _toggleDrawer(null),
                          ),
                        ],

                        const SizedBox(height: IsoSpacing.md),

                        // 1-Row Quick Size Rail
                        _QuickSizeRail(
                          threads: state.filteredThreads,
                          selected: selected,
                          onSelect: notifier.selectThread,
                        ),
                      ],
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

                    // Two-Column Hairline Typographic Readout
                    _ThreadReadoutGrid(
                      spec: selected,
                      useFormTap: activeFormTap,
                    ),

                    // Clean 3-Tab Hairline Engineering Specs
                    _ThreadSpecTabsSection(
                      spec: selected,
                      useFormTap: activeFormTap,
                      activeTab: _specTab,
                      onTabChanged: (tab) => setState(() => _specTab = tab),
                    ),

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
                          key: const Key('copy_thread_btn'),
                          onPressed: () => _copySummary(selected),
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
                            'Copy Thread Summary',
                            style: IsoTypography.buttonLabel(
                              tokens.btnPrimaryFg,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: IsoSpacing.xxl,
                        vertical: IsoSpacing.xl,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(IsoSpacing.xl),
                        decoration: BoxDecoration(
                          color: tokens.surfaceElevated,
                          borderRadius: BorderRadius.circular(IsoRadii.panel),
                          border: Border.all(color: tokens.borderHairline),
                        ),
                        child: Text(
                          'No threads match "${state.searchQuery}" in ${state.selectedFamily.label}.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: tokens.textSecondary,
                          ),
                        ),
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

class _ThreadHeader extends StatelessWidget {
  const _ThreadHeader({
    required this.family,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final ThreadFamily family;
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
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

class _ThreadCalloutPill extends StatelessWidget {
  const _ThreadCalloutPill({
    required this.familyLabel,
    required this.threadLabel,
    required this.toleranceTag,
    required this.useFormTap,
    required this.canUseFormTap,
    required this.familyActive,
    required this.threadActive,
    required this.onTapFamily,
    required this.onTapThread,
    required this.onTapMode,
  });

  final String familyLabel;
  final String threadLabel;
  final String? toleranceTag;
  final bool useFormTap;
  final bool canUseFormTap;
  final bool familyActive;
  final bool threadActive;
  final VoidCallback onTapFamily;
  final VoidCallback onTapThread;
  final VoidCallback onTapMode;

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
            // Cell 1: Family Trigger
            Expanded(
              flex: 11,
              child: _PillCell(
                cellKey: const Key('thread_family_trigger'),
                label: 'FAMILY',
                value: familyLabel,
                valueColor: tokens.textPrimary,
                active: familyActive,
                trailingSymbol: '▾',
                onTap: onTapFamily,
              ),
            ),
            const SizedBox(width: 4),

            // Cell 2: Primary Thread Size Trigger (recessed)
            Expanded(
              flex: 14,
              child: _PillCell(
                cellKey: const Key('thread_size_trigger'),
                label: 'THREAD',
                labelRight: toleranceTag,
                value: threadLabel,
                valueColor: tokens.accentHole,
                valueFontSize: 18,
                recessed: true,
                active: threadActive,
                trailingSymbol: '▾',
                onTap: onTapThread,
              ),
            ),
            const SizedBox(width: 4),

            // Cell 3: Cut / Form Tap Mode Toggle
            Expanded(
              flex: 8,
              child: _PillCell(
                cellKey: const Key('thread_tap_mode_btn'),
                label: 'TAP',
                value: useFormTap ? 'Form' : 'Cut',
                valueColor: tokens.textPrimary,
                active: false,
                trailingSymbol: '⇄',
                trailingOpacity: canUseFormTap ? 0.65 : 0.2,
                onTap: onTapMode,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillCell extends StatelessWidget {
  const _PillCell({
    required this.cellKey,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.active,
    required this.trailingSymbol,
    required this.onTap,
    this.labelRight,
    this.recessed = false,
    this.valueFontSize = 15,
    this.trailingOpacity = 0.55,
  });

  final Key cellKey;
  final String label;
  final String? labelRight;
  final String value;
  final Color valueColor;
  final bool active;
  final bool recessed;
  final double valueFontSize;
  final String trailingSymbol;
  final double trailingOpacity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return InkWell(
      key: cellKey,
      borderRadius: BorderRadius.circular(IsoRadii.field),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: (recessed || active)
              ? tokens.surfaceRecessed
              : Colors.transparent,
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: IsoTypography.fieldLabel(tokens.textMuted),
                  ),
                ),
                if (labelRight != null) ...[
                  const SizedBox(width: 4),
                  Text(
                    labelRight!,
                    overflow: TextOverflow.ellipsis,
                    style: IsoTypography.mono(tokens.textMuted, fontSize: 9),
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
                      fontSize: valueFontSize,
                      fontWeight: FontWeight.w600,
                      color: valueColor,
                      fontFeatures: IsoTypography.tabularFeatures,
                    ),
                  ),
                ),
                Text(
                  trailingSymbol,
                  style: TextStyle(
                    fontSize: 10,
                    color: tokens.textMuted.withValues(alpha: trailingOpacity),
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

class _FamilyDrawerPanel extends StatelessWidget {
  const _FamilyDrawerPanel({
    required this.selected,
    required this.onSelect,
    required this.onDone,
  });

  final ThreadFamily selected;
  final ValueChanged<ThreadFamily> onSelect;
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
              Text(
                'THREAD STANDARD FAMILY',
                style: IsoTypography.fieldLabel(tokens.textSecondary),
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
          Wrap(
            spacing: IsoSpacing.xs,
            runSpacing: IsoSpacing.xs,
            children: [
              for (final family in ThreadFamily.values)
                InkWell(
                  key: Key('thread_family_${family.code}'),
                  borderRadius: BorderRadius.circular(IsoRadii.chip),
                  onTap: () => onSelect(family),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected == family
                          ? tokens.accentHole
                          : tokens.surfaceRecessed,
                      borderRadius: BorderRadius.circular(IsoRadii.chip),
                      border: Border.all(
                        color: selected == family
                            ? tokens.accentHole
                            : tokens.borderHairline,
                      ),
                    ),
                    child: Text(
                      family.shortLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected == family
                            ? tokens.chipSelectedHoleFg
                            : tokens.textSecondary,
                      ),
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

class _ThreadPickerDrawerPanel extends StatelessWidget {
  const _ThreadPickerDrawerPanel({
    required this.searchController,
    required this.hasSearchText,
    required this.threads,
    required this.selected,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSelect,
    required this.onDone,
  });

  final TextEditingController searchController;
  final bool hasSearchText;
  final List<ThreadSpec> threads;
  final ThreadSpec? selected;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<ThreadSpec> onSelect;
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
              Text(
                'SELECT THREAD SIZE',
                style: IsoTypography.fieldLabel(tokens.textSecondary),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: tokens.surfaceRecessed,
              borderRadius: BorderRadius.circular(IsoRadii.track),
              border: Border.all(color: tokens.borderHairline),
            ),
            child: Row(
              children: [
                Icon(Icons.search, size: 15, color: tokens.textMuted),
                const SizedBox(width: IsoSpacing.sm),
                Expanded(
                  child: TextField(
                    key: const Key('thread_search_input'),
                    controller: searchController,
                    onChanged: onSearchChanged,
                    style: TextStyle(fontSize: 12.5, color: tokens.textPrimary),
                    decoration: InputDecoration(
                      hintText:
                          'Filter by size, pitch, or drill Ø (e.g. M10, 6.8)',
                      hintStyle: TextStyle(
                        fontSize: 12,
                        color: tokens.textMuted,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),
                ),
                if (hasSearchText)
                  InkWell(
                    onTap: onClearSearch,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close,
                        size: 14,
                        color: tokens.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: IsoSpacing.sm),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 132),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: IsoSpacing.xs,
                runSpacing: IsoSpacing.xs,
                children: [
                  for (final spec in threads)
                    InkWell(
                      key: Key('thread_picker_item_${spec.designation}'),
                      borderRadius: BorderRadius.circular(IsoRadii.chip),
                      onTap: () => onSelect(spec),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected == spec
                              ? tokens.accentHole
                              : tokens.surfaceRecessed,
                          borderRadius: BorderRadius.circular(IsoRadii.chip),
                          border: Border.all(
                            color: selected == spec
                                ? tokens.accentHole
                                : tokens.borderHairline,
                          ),
                        ),
                        child: Text(
                          spec.designation,
                          style: IsoTypography.mono(
                            selected == spec
                                ? tokens.chipSelectedHoleFg
                                : tokens.textPrimary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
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

class _QuickSizeRail extends StatelessWidget {
  const _QuickSizeRail({
    required this.threads,
    required this.selected,
    required this.onSelect,
  });

  final List<ThreadSpec> threads;
  final ThreadSpec? selected;
  final ValueChanged<ThreadSpec> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final profileMeta = selected != null
        ? '${selected!.flankAngleDeg}° · '
              '${selected!.isTapered ? 'Taper ${selected!.taperRatio}' : 'Parallel'}'
              '${selected!.toleranceClass != null ? ' · ${selected!.toleranceClass}' : ''}'
        : '';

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
                  'Quick sizes',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10.5, color: tokens.textMuted),
                ),
              ),
              if (profileMeta.isNotEmpty) ...[
                const SizedBox(width: IsoSpacing.sm),
                Flexible(
                  child: Text(
                    profileMeta,
                    overflow: TextOverflow.ellipsis,
                    style: IsoTypography.mono(tokens.textMuted, fontSize: 10.5),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 5),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final spec in threads) ...[
                InkWell(
                  key: Key('thread_item_${spec.designation}'),
                  borderRadius: BorderRadius.circular(IsoRadii.chip),
                  onTap: () => onSelect(spec),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: selected == spec
                          ? tokens.accentHoleFill
                          : tokens.surfaceRecessed,
                      borderRadius: BorderRadius.circular(IsoRadii.chip),
                      border: Border.all(
                        color: selected == spec
                            ? tokens.accentHole
                            : tokens.borderHairline,
                      ),
                    ),
                    child: Text(
                      spec.designation,
                      style: IsoTypography.mono(
                        selected == spec
                            ? tokens.accentHole
                            : tokens.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (spec != threads.last) const SizedBox(width: 5),
              ],
            ],
          ),
        ),
      ],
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
                        'H₁ ${formatThreadMm(spec.threadDepthMm)}',
                        style: IsoTypography.mono(
                          tokens.textMuted,
                          fontSize: 10,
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
                          'CHAMFER 90°',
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
                    'Ø${formatThreadMm(spec.chamferDiameterMm)}',
                    style: IsoTypography.camValue(tokens.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pitch ${formatThreadMm(spec.pitchMm)} mm',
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
    required this.useFormTap,
    required this.activeTab,
    required this.onTabChanged,
  });

  final ThreadSpec spec;
  final bool useFormTap;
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
                  tabKey: const Key('thread_spec_tab_prep'),
                  label: 'Prep & Depth',
                  active: activeTab == _ThreadSpecTab.prep,
                  onTap: () => onTabChanged(_ThreadSpecTab.prep),
                ),
                _SpecTabButton(
                  tabKey: const Key('thread_spec_tab_geom'),
                  label: 'Geometry',
                  active: activeTab == _ThreadSpecTab.geometry,
                  onTap: () => onTabChanged(_ThreadSpecTab.geometry),
                ),
                _SpecTabButton(
                  tabKey: const Key('thread_spec_tab_clr'),
                  label: 'Clearance',
                  active: activeTab == _ThreadSpecTab.clearance,
                  onTap: () => onTabChanged(_ThreadSpecTab.clearance),
                ),
              ],
            ),
          ),
          const SizedBox(height: IsoSpacing.md),
          if (activeTab == _ThreadSpecTab.prep) _buildPrepRows(tokens),
          if (activeTab == _ThreadSpecTab.geometry) _buildGeometryRows(tokens),
          if (activeTab == _ThreadSpecTab.clearance)
            _buildClearanceRows(tokens),
        ],
      ),
    );
  }

  Widget _buildPrepRows(IsoThemeTokens tokens) {
    final form = spec.formTapRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (form != null)
          _SpecRow(
            rowKey: const Key('thread_form_tap_card'),
            label: useFormTap ? 'Cut Tap Predrill' : 'Form / Roll Tap Predrill',
            value:
                'Ø${formatThreadMm(useFormTap ? spec.cutTapRange.recommendedMm : form.recommendedMm)} mm',
            highlight: true,
          )
        else
          const _SpecRow(
            label: 'Form / Roll Tap',
            value: 'Cut tap only (pipe)',
            muted: true,
          ),
        _SpecRow(
          label: 'Min Engagement (Steel / Alu)',
          value:
              '${formatThreadMm(spec.minEngagementSteelMm)} / '
              '${formatThreadMm(spec.minEngagementAluminumMm)} mm',
        ),
        _SpecRow(
          label: 'Blind Extra (Bottom / Plug)',
          value:
              '+${formatThreadMm(spec.blindExtraBottomingMm)} / '
              '+${formatThreadMm(spec.blindExtraPlugMm)} mm',
        ),
      ],
    );
  }

  Widget _buildGeometryRows(IsoThemeTokens tokens) {
    final tolSuffix = spec.toleranceClass != null
        ? ' (${spec.toleranceClass})'
        : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SpecRow(
          label: 'Major Diameter (d)',
          value: '${formatThreadMm(spec.majorDiameterMm)} mm',
        ),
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
      ],
    );
  }

  Widget _buildClearanceRows(IsoThemeTokens tokens) {
    final clr = spec.clearance;
    final cb = spec.counterbore;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
            label: 'Clearance Holes (ISO 273)',
            value: spec.isTapered
                ? 'N/A for tapered pipe'
                : 'No clearance data available',
            muted: true,
          ),
        if (cb != null) ...[
          const SizedBox(height: IsoSpacing.sm),
          _SpecRow(
            label: 'DIN 974-1 SHCS Counterbore',
            value:
                'Ø${formatThreadMm(cb.diameterMm)} × ${formatThreadMm(cb.depthMm)} mm',
          ),
        ],
      ],
    );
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
      padding: const EdgeInsets.only(bottom: 7),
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
              fontSize: 12,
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
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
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
