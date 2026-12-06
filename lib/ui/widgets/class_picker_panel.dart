import 'package:material_ui/material_ui.dart';

import '../../domain/iso286/iso286.dart';
import '../../state/calculator_state.dart';
import '../theme/iso_theme_tokens.dart';

/// Quick-tap presets matching `design/mockups/06_approved_minimal_fit.html`.
const List<HoleToleranceClass> quickHoleClasses = <HoleToleranceClass>[
  HoleToleranceClass(HoleDeviation.h, ItGrade.it6),
  HoleToleranceClass(HoleDeviation.h, ItGrade.it7),
  HoleToleranceClass(HoleDeviation.h, ItGrade.it8),
  HoleToleranceClass(HoleDeviation.g, ItGrade.it7),
  HoleToleranceClass(HoleDeviation.js, ItGrade.it7),
  HoleToleranceClass(HoleDeviation.k, ItGrade.it7),
  HoleToleranceClass(HoleDeviation.p, ItGrade.it7),
];

const List<ShaftToleranceClass> quickShaftClasses = <ShaftToleranceClass>[
  ShaftToleranceClass(ShaftDeviation.f, ItGrade.it7),
  ShaftToleranceClass(ShaftDeviation.g, ItGrade.it6),
  ShaftToleranceClass(ShaftDeviation.h, ItGrade.it6),
  ShaftToleranceClass(ShaftDeviation.js, ItGrade.it6),
  ShaftToleranceClass(ShaftDeviation.k, ItGrade.it6),
  ShaftToleranceClass(ShaftDeviation.m, ItGrade.it6),
  ShaftToleranceClass(ShaftDeviation.p, ItGrade.it6),
];

/// Inline expandable dual-drum ISO 286 tolerance class picker with quick-tap chips
/// and a `None` toggle to support Hole-only or Shaft-only calculations.
class ClassPickerPanel extends StatefulWidget {
  const ClassPickerPanel({
    super.key,
    required this.mode,
    required this.holeClass,
    required this.shaftClass,
    required this.canClearActive,
    required this.onSelectHole,
    required this.onSelectShaft,
    required this.onDone,
  });

  final ActivePicker mode;
  final HoleToleranceClass? holeClass;
  final ShaftToleranceClass? shaftClass;
  final bool canClearActive;
  final ValueChanged<HoleToleranceClass?> onSelectHole;
  final ValueChanged<ShaftToleranceClass?> onSelectShaft;
  final VoidCallback onDone;

  @override
  State<ClassPickerPanel> createState() => _ClassPickerPanelState();
}

class _ClassPickerPanelState extends State<ClassPickerPanel> {
  static const double _itemExtent = 36.0;

  late FixedExtentScrollController _letterController;
  late FixedExtentScrollController _gradeController;
  bool _syncingControllers = false;

  int get _currentLetterIndex => widget.mode == ActivePicker.hole
      ? (widget.holeClass?.deviation ?? HoleDeviation.h).index
      : (widget.shaftClass?.deviation ?? ShaftDeviation.g).index;

  int get _currentGradeIndex => widget.mode == ActivePicker.hole
      ? (widget.holeClass?.grade ?? ItGrade.it7).index
      : (widget.shaftClass?.grade ?? ItGrade.it6).index;

  @override
  void initState() {
    super.initState();
    _letterController = FixedExtentScrollController(
      initialItem: _currentLetterIndex,
    );
    _gradeController = FixedExtentScrollController(
      initialItem: _currentGradeIndex,
    );
  }

  @override
  void didUpdateWidget(covariant ClassPickerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetLetter = _currentLetterIndex;
    final targetGrade = _currentGradeIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncingControllers = true;
      if (_letterController.hasClients &&
          _letterController.selectedItem != targetLetter) {
        _letterController.jumpToItem(targetLetter);
      }
      if (_gradeController.hasClients &&
          _gradeController.selectedItem != targetGrade) {
        _gradeController.jumpToItem(targetGrade);
      }
      _syncingControllers = false;
    });
  }

  @override
  void dispose() {
    _letterController.dispose();
    _gradeController.dispose();
    super.dispose();
  }

  void _onLetterChanged(int index) {
    if (_syncingControllers) return;
    if (widget.mode == ActivePicker.hole) {
      final grade = widget.holeClass?.grade ?? ItGrade.it7;
      widget.onSelectHole(
        HoleToleranceClass(HoleDeviation.values[index], grade),
      );
    } else {
      final grade = widget.shaftClass?.grade ?? ItGrade.it6;
      widget.onSelectShaft(
        ShaftToleranceClass(ShaftDeviation.values[index], grade),
      );
    }
  }

  void _onGradeChanged(int index) {
    if (_syncingControllers) return;
    if (widget.mode == ActivePicker.hole) {
      final dev = widget.holeClass?.deviation ?? HoleDeviation.h;
      widget.onSelectHole(HoleToleranceClass(dev, ItGrade.values[index]));
    } else {
      final dev = widget.shaftClass?.deviation ?? ShaftDeviation.g;
      widget.onSelectShaft(ShaftToleranceClass(dev, ItGrade.values[index]));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    final isHole = widget.mode == ActivePicker.hole;
    final isCurrentlyNone = isHole
        ? widget.holeClass == null
        : widget.shaftClass == null;

    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceElevated,
        borderRadius: BorderRadius.circular(IsoRadii.panel),
        border: Border.all(color: tokens.borderHairline),
      ),
      padding: const EdgeInsets.all(IsoSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isHole ? 'SELECT HOLE CLASS' : 'SELECT SHAFT CLASS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.88,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
              if (widget.canClearActive || isCurrentlyNone)
                Padding(
                  padding: const EdgeInsets.only(right: IsoSpacing.sm),
                  child: InkWell(
                    key: Key(isHole ? 'clear_hole_btn' : 'clear_shaft_btn'),
                    borderRadius: BorderRadius.circular(IsoRadii.chip),
                    onTap: () {
                      if (isHole) {
                        widget.onSelectHole(null);
                      } else {
                        widget.onSelectShaft(null);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isCurrentlyNone
                            ? tokens.surfaceHover
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(IsoRadii.chip),
                        border: Border.all(
                          color: isCurrentlyNone
                              ? tokens.borderStrong
                              : tokens.borderHairline,
                        ),
                      ),
                      child: Text(
                        'None',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isCurrentlyNone
                              ? tokens.textPrimary
                              : tokens.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              GestureDetector(
                key: const Key('picker_done_btn'),
                onTap: widget.onDone,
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
            children: isHole
                ? quickHoleClasses.map((cls) {
                    final selected = widget.holeClass == cls;
                    return _QuickChip(
                      label: cls.designation,
                      selected: selected,
                      selectedBg: tokens.accentHole,
                      selectedFg: tokens.chipSelectedHoleFg,
                      onTap: () => widget.onSelectHole(cls),
                    );
                  }).toList()
                : quickShaftClasses.map((cls) {
                    final selected = widget.shaftClass == cls;
                    return _QuickChip(
                      label: cls.designation,
                      selected: selected,
                      selectedBg: tokens.textPrimary,
                      selectedFg: tokens.surfaceCanvas,
                      onTap: () => widget.onSelectShaft(cls),
                    );
                  }).toList(),
          ),
          const SizedBox(height: IsoSpacing.md),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: tokens.borderHairline)),
            ),
            padding: const EdgeInsets.only(top: IsoSpacing.sm),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 56,
                  height: _itemExtent,
                  child: IgnorePointer(
                    child: Container(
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
                      child: _DrumColumn(
                        label: 'POSITION',
                        controller: _letterController,
                        itemExtent: _itemExtent,
                        items: isHole
                            ? HoleDeviation.values.map((d) => d.code).toList()
                            : ShaftDeviation.values.map((d) => d.code).toList(),
                        selectedIndex: _currentLetterIndex,
                        onSelectedItemChanged: _onLetterChanged,
                      ),
                    ),
                    const SizedBox(width: IsoSpacing.sm),
                    Expanded(
                      child: _DrumColumn(
                        label: 'IT GRADE',
                        controller: _gradeController,
                        itemExtent: _itemExtent,
                        items: ItGrade.values.map((g) => g.label).toList(),
                        selectedIndex: _currentGradeIndex,
                        onSelectedItemChanged: _onGradeChanged,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.selectedBg,
    required this.selectedFg,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedBg;
  final Color selectedFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return InkWell(
      borderRadius: BorderRadius.circular(IsoRadii.chip),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? selectedBg : tokens.surfaceRecessed,
          borderRadius: BorderRadius.circular(IsoRadii.chip),
          border: Border.all(
            color: selected ? selectedBg : tokens.borderHairline,
          ),
        ),
        child: Text(
          label,
          style: IsoTypography.mono(
            selected ? selectedFg : tokens.textSecondary,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _DrumColumn extends StatelessWidget {
  const _DrumColumn({
    required this.label,
    required this.controller,
    required this.itemExtent,
    required this.items,
    required this.selectedIndex,
    required this.onSelectedItemChanged,
  });

  final String label;
  final FixedExtentScrollController controller;
  final double itemExtent;
  final List<String> items;
  final int selectedIndex;
  final ValueChanged<int> onSelectedItemChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.isoTokens;
    return Column(
      children: [
        Text(label, style: IsoTypography.fieldLabel(tokens.textMuted)),
        const SizedBox(height: IsoSpacing.xxs),
        SizedBox(
          height: itemExtent * 3,
          child: ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: itemExtent,
            physics: const FixedExtentScrollPhysics(),
            diameterRatio: 2.4,
            overAndUnderCenterOpacity: 0.45,
            onSelectedItemChanged: onSelectedItemChanged,
            childDelegate: ListWheelChildBuilderDelegate(
              childCount: items.length,
              builder: (context, index) {
                final isSelected = index == selectedIndex;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    controller.animateToItem(
                      index,
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOut,
                    );
                    onSelectedItemChanged(index);
                  },
                  child: Center(
                    child: Text(
                      items[index],
                      style: IsoTypography.mono(
                        isSelected ? tokens.textPrimary : tokens.textMuted,
                        fontSize: isSelected ? 16 : 14,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
