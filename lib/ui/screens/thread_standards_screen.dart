import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/threads/threads.dart';
import '../../state/calculator_providers.dart';
import '../../state/thread_providers.dart';
import '../theme/iso_theme_tokens.dart';

/// Offline shop-floor reference for ISO Metric Coarse, Metric Fine, and Gas/Pipe threads.
class ThreadStandardsScreen extends ConsumerStatefulWidget {
  const ThreadStandardsScreen({super.key});

  @override
  ConsumerState<ThreadStandardsScreen> createState() =>
      _ThreadStandardsScreenState();
}

class _ThreadStandardsScreenState extends ConsumerState<ThreadStandardsScreen> {
  late final TextEditingController _searchController;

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
    final themeMode = ref.watch(calculatorProvider.select((s) => s.themeMode));
    final toggleTheme = ref.read(calculatorProvider.notifier).toggleTheme;
    final tokens = context.isoTokens;
    final selected = state.selectedThread;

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
                  _ThreadHeader(
                    family: state.selectedFamily,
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
                        _FamilySelectorBar(
                          selected: state.selectedFamily,
                          onSelect: notifier.selectFamily,
                        ),
                        const SizedBox(height: IsoSpacing.md),
                        _SearchField(
                          controller: _searchController,
                          hasText: state.searchQuery.isNotEmpty,
                          onChanged: notifier.setSearchQuery,
                          onClear: () {
                            _searchController.clear();
                            notifier.setSearchQuery('');
                          },
                        ),
                        const SizedBox(height: IsoSpacing.md),
                        _ThreadChipGrid(
                          threads: state.filteredThreads,
                          selected: selected,
                          onSelect: notifier.selectThread,
                        ),
                        const SizedBox(height: IsoSpacing.lg),
                        if (selected != null) ...[
                          _ThreadDetailCard(spec: selected),
                          const SizedBox(height: IsoSpacing.lg),
                          SizedBox(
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
                        ] else
                          Container(
                            padding: const EdgeInsets.all(IsoSpacing.xl),
                            decoration: BoxDecoration(
                              color: tokens.surfaceElevated,
                              borderRadius: BorderRadius.circular(
                                IsoRadii.panel,
                              ),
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

class _FamilySelectorBar extends StatelessWidget {
  const _FamilySelectorBar({required this.selected, required this.onSelect});

  final ThreadFamily selected;
  final ValueChanged<ThreadFamily> onSelect;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final family in ThreadFamily.values) ...[
            InkWell(
              key: Key('thread_family_${family.code}'),
              borderRadius: BorderRadius.circular(IsoRadii.chip),
              onTap: () => onSelect(family),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: selected == family
                      ? tokens.accentHole
                      : tokens.surfaceElevated,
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
            if (family != ThreadFamily.values.last)
              const SizedBox(width: IsoSpacing.xs),
          ],
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hasText,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final bool hasText;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.field),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Row(
        children: [
          Icon(Icons.search, size: 16, color: tokens.textMuted),
          const SizedBox(width: IsoSpacing.sm),
          Expanded(
            child: TextField(
              key: const Key('thread_search_input'),
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(fontSize: 13, color: tokens.textPrimary),
              decoration: InputDecoration(
                hintText:
                    'Filter by size, pitch, or drill Ø (e.g. M10, 6.8, 1/2)',
                hintStyle: TextStyle(fontSize: 12.5, color: tokens.textMuted),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
              ),
            ),
          ),
          if (hasText)
            InkWell(
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close, size: 15, color: tokens.textMuted),
              ),
            ),
        ],
      ),
    );
  }
}

class _ThreadChipGrid extends StatelessWidget {
  const _ThreadChipGrid({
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
    return Container(
      constraints: const BoxConstraints(maxHeight: 154),
      padding: const EdgeInsets.all(IsoSpacing.sm),
      decoration: BoxDecoration(
        color: tokens.surfaceRecessed,
        borderRadius: BorderRadius.circular(IsoRadii.panel),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: SingleChildScrollView(
        child: Wrap(
          spacing: IsoSpacing.xs,
          runSpacing: IsoSpacing.xs,
          children: [
            for (final spec in threads)
              InkWell(
                key: Key('thread_item_${spec.designation}'),
                borderRadius: BorderRadius.circular(IsoRadii.chip),
                onTap: () => onSelect(spec),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected == spec
                        ? tokens.accentHoleFill
                        : tokens.surfaceElevated,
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
                      selected == spec ? tokens.accentHole : tokens.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThreadDetailCard extends StatelessWidget {
  const _ThreadDetailCard({required this.spec});

  final ThreadSpec spec;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final cut = spec.cutTapRange;
    final form = spec.formTapRange;
    final tolTag = spec.toleranceClass != null
        ? ' (${spec.toleranceClass})'
        : '';

    return Container(
      key: const Key('thread_detail_card'),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  spec.designation,
                  overflow: TextOverflow.ellipsis,
                  style: IsoTypography.camValue(tokens.textPrimary),
                ),
              ),
              const SizedBox(width: IsoSpacing.sm),
              Text(
                '${spec.flankAngleDeg}°${spec.isTapered ? ' · Taper ${spec.taperRatio}' : ' · Parallel'}',
                style: IsoTypography.mono(tokens.textSecondary, fontSize: 11),
              ),
            ],
          ),
          const SizedBox(height: IsoSpacing.lg),
          // Primary shop-floor highlight: Cut Tap Predrill (with ISO Min–Max) & Pitch
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _HighlightTile(
                  label: 'CUT TAP PREDRILL',
                  value: 'Ø${formatThreadMm(cut.recommendedMm)}',
                  unit:
                      '${formatThreadMm(cut.minMm)} – ${formatThreadMm(cut.maxMm)} mm',
                  accentColor: tokens.accentHole,
                ),
              ),
              const SizedBox(width: IsoSpacing.sm),
              Expanded(
                child: _HighlightTile(
                  label: spec.tpi != null ? 'PITCH / TPI' : 'PITCH',
                  value: formatThreadMm(spec.pitchMm),
                  unit: spec.tpi != null
                      ? 'mm (${formatThreadMm(spec.tpi!)} TPI)'
                      : 'mm',
                  accentColor: tokens.textPrimary,
                ),
              ),
            ],
          ),
          if (form != null) ...[
            const SizedBox(height: IsoSpacing.sm),
            Container(
              key: const Key('thread_form_tap_card'),
              padding: const EdgeInsets.symmetric(
                horizontal: IsoSpacing.md,
                vertical: IsoSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: tokens.surfaceRecessed,
                borderRadius: BorderRadius.circular(IsoRadii.field),
                border: Border.all(color: tokens.borderHairline),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'FORM / ROLL TAP PREDRILL',
                          style: IsoTypography.fieldLabel(tokens.textMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Min–Max: ${formatThreadMm(form.minMm)} – ${formatThreadMm(form.maxMm)} mm',
                          style: IsoTypography.mono(
                            tokens.textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: IsoSpacing.sm),
                  Text(
                    'Ø${formatThreadMm(form.recommendedMm)} mm',
                    style: IsoTypography.mono(
                      tokens.accentHole,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: IsoSpacing.lg),
          Text(
            'MACHINING PREP',
            style: IsoTypography.fieldLabel(tokens.textMuted),
          ),
          const SizedBox(height: IsoSpacing.xs),
          _InfoRow(
            label: 'Lead-In Chamfer (90°)',
            value: 'Ø${formatThreadMm(spec.chamferDiameterMm)} mm',
            highlight: true,
          ),
          _InfoRow(
            label: 'Min Thread Depth (Steel / Alu)',
            value:
                '${formatThreadMm(spec.minEngagementSteelMm)} / '
                '${formatThreadMm(spec.minEngagementAluminumMm)} mm',
          ),
          _InfoRow(
            label: 'Blind Extra Depth (Bottom / Plug)',
            value:
                '+${formatThreadMm(spec.blindExtraBottomingMm)} / '
                '+${formatThreadMm(spec.blindExtraPlugMm)} mm',
          ),
          const SizedBox(height: IsoSpacing.lg),
          Text(
            'THREAD GEOMETRY$tolTag',
            style: IsoTypography.fieldLabel(tokens.textMuted),
          ),
          const SizedBox(height: IsoSpacing.xs),
          _InfoRow(
            label: 'Major Diameter (d)',
            value: '${formatThreadMm(spec.majorDiameterMm)} mm',
          ),
          _InfoRow(
            label: 'Pitch Diameter (D₂)',
            value: spec.pitchDiameterRange != null
                ? '${formatThreadMm(spec.pitchDiameterRange!.minMm)} – '
                      '${formatThreadMm(spec.pitchDiameterRange!.maxMm)} mm'
                : '${formatThreadMm(spec.pitchDiameterMm)} mm',
          ),
          _InfoRow(
            label: 'Minor Diameter (D₁)',
            value:
                '${formatThreadMm(cut.minMm)} – ${formatThreadMm(cut.maxMm)} mm',
          ),
          _InfoRow(
            label: 'Thread Depth (H₁)',
            value: '${formatThreadMm(spec.threadDepthMm)} mm',
          ),
          if (spec.clearance != null) ...[
            const SizedBox(height: IsoSpacing.lg),
            Text(
              'CLEARANCE HOLES (ISO 273)',
              style: IsoTypography.fieldLabel(tokens.textMuted),
            ),
            const SizedBox(height: IsoSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: _MiniMetricBox(
                    label: 'FINE',
                    value: spec.clearance!.fineMm != null
                        ? 'Ø${formatThreadMm(spec.clearance!.fineMm!)}'
                        : '—',
                  ),
                ),
                const SizedBox(width: IsoSpacing.xs),
                Expanded(
                  child: _MiniMetricBox(
                    label: 'MEDIUM',
                    value: 'Ø${formatThreadMm(spec.clearance!.mediumMm)}',
                    emphasized: true,
                  ),
                ),
                const SizedBox(width: IsoSpacing.xs),
                Expanded(
                  child: _MiniMetricBox(
                    label: 'COARSE',
                    value: spec.clearance!.coarseMm != null
                        ? 'Ø${formatThreadMm(spec.clearance!.coarseMm!)}'
                        : '—',
                  ),
                ),
              ],
            ),
          ],
          if (spec.counterbore != null) ...[
            const SizedBox(height: IsoSpacing.lg),
            Text(
              'COUNTERBORE (DIN 974-1 SHCS)',
              style: IsoTypography.fieldLabel(tokens.textMuted),
            ),
            const SizedBox(height: IsoSpacing.xs),
            _InfoRow(
              label: 'Diameter × Depth',
              value:
                  'Ø${formatThreadMm(spec.counterbore!.diameterMm)} × '
                  '${formatThreadMm(spec.counterbore!.depthMm)} mm',
            ),
          ],
        ],
      ),
    );
  }
}

class _HighlightTile extends StatelessWidget {
  const _HighlightTile({
    required this.label,
    required this.value,
    required this.unit,
    required this.accentColor,
  });

  final String label;
  final String value;
  final String unit;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Container(
      padding: const EdgeInsets.all(IsoSpacing.md),
      decoration: BoxDecoration(
        color: tokens.surfaceRecessed,
        borderRadius: BorderRadius.circular(IsoRadii.field),
        border: Border.all(color: tokens.borderHairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: IsoTypography.fieldLabel(tokens.textMuted)),
          const SizedBox(height: IsoSpacing.xxs),
          Text(value, style: IsoTypography.camValue(accentColor)),
          Text(
            unit,
            style: IsoTypography.mono(tokens.textSecondary, fontSize: 10.5),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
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
            style: IsoTypography.mono(
              highlight ? tokens.accentHole : tokens.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniMetricBox extends StatelessWidget {
  const _MiniMetricBox({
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
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: tokens.surfaceRecessed,
        borderRadius: BorderRadius.circular(IsoRadii.chip),
        border: Border.all(
          color: emphasized ? tokens.borderStrong : tokens.borderHairline,
        ),
      ),
      child: Column(
        children: [
          Text(label, style: IsoTypography.fieldLabel(tokens.textMuted)),
          const SizedBox(height: 3),
          Text(
            value,
            style: IsoTypography.mono(
              emphasized ? tokens.textPrimary : tokens.textSecondary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
