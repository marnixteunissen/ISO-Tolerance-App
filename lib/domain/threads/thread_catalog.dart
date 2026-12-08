import 'thread_models.dart';
import 'thread_tables.dart';

/// Pure-Dart offline lookup and search engine for standard screw & gas threads.
abstract final class ThreadCatalog {
  /// Returns all threads belonging to [family], or all threads when [family] is `null`.
  static List<ThreadSpec> byFamily(ThreadFamily? family) {
    return switch (family) {
      ThreadFamily.metricCoarse => metricCoarseThreads,
      ThreadFamily.metricFine => metricFineThreads,
      ThreadFamily.bspp => bsppThreads,
      ThreadFamily.bspt => bsptThreads,
      ThreadFamily.npt => nptThreads,
      ThreadFamily.unc => uncThreads,
      ThreadFamily.unf => unfThreads,
      null => allThreads,
    };
  }

  /// Complete ordered catalog across all supported thread families.
  static final List<ThreadSpec> allThreads = List<ThreadSpec>.unmodifiable([
    ...metricCoarseThreads,
    ...metricFineThreads,
    ...bsppThreads,
    ...bsptThreads,
    ...nptThreads,
    ...uncThreads,
    ...unfThreads,
  ]);

  /// Filters threads by optional [family] and free-text [query].
  ///
  /// Matches against designation (normalizing `x` and `×`), pitch, TPI,
  /// predrill diameter, and clearance medium diameter.
  static List<ThreadSpec> search({ThreadFamily? family, String query = ''}) {
    final source = byFamily(family);
    final normalized = _normalizeQuery(query);
    if (normalized.isEmpty) {
      return source;
    }

    return source
        .where((spec) {
          final designation = _normalizeQuery(spec.designation);
          if (designation.contains(normalized)) return true;

          final drillStr = _formatCompact(spec.cutTapDrillMm);
          if (drillStr.contains(normalized)) return true;

          final pitchStr = _formatCompact(spec.pitchMm);
          if (pitchStr.contains(normalized)) return true;

          if (spec.tpi != null &&
              _formatCompact(spec.tpi!).contains(normalized)) {
            return true;
          }

          if (spec.clearance != null &&
              _formatCompact(spec.clearance!.mediumMm).contains(normalized)) {
            return true;
          }

          return false;
        })
        .toList(growable: false);
  }

  /// Looks up a single thread by exact designation (case-insensitive, `x`/`×` normalized).
  static ThreadSpec? findByDesignation(String designation) {
    final target = _normalizeQuery(designation);
    for (final spec in allThreads) {
      if (_normalizeQuery(spec.designation) == target) {
        return spec;
      }
    }
    return null;
  }

  /// Formats a single-line shop-floor summary suitable for clipboard copying.
  static String formatSummary(ThreadSpec spec) {
    final cut = spec.cutTapRange;
    final form = spec.formTapRange;
    final parts = <String>[
      '${spec.designation} (${spec.standard})',
      if (spec.tpi != null)
        'Pitch: ${_formatCompact(spec.pitchMm)} mm (${_formatCompact(spec.tpi!)} TPI)'
      else
        'Pitch: ${_formatCompact(spec.pitchMm)} mm',
      'Predrill: Ø${_formatCompact(cut.recommendedMm)} mm '
          '(${_formatCompact(cut.minMm)}–${_formatCompact(cut.maxMm)})',
      if (form != null)
        'Form Tap: Ø${_formatCompact(form.recommendedMm)} mm '
            '(${_formatCompact(form.minMm)}–${_formatCompact(form.maxMm)})',
      'Chamfer: Ø${_formatCompact(spec.chamferDiameterMm)}×90°',
      if (spec.clearance != null)
        'Clearance (F/M/C): '
            '${spec.clearance!.fineMm != null ? _formatCompact(spec.clearance!.fineMm!) : '—'}/'
            '${_formatCompact(spec.clearance!.mediumMm)}/'
            '${spec.clearance!.coarseMm != null ? _formatCompact(spec.clearance!.coarseMm!) : '—'} mm',
      'Major/Pitch/Minor: '
          '${_formatCompact(spec.majorDiameterMm)}/'
          '${_formatCompact(spec.pitchDiameterMm)}/'
          '${_formatCompact(spec.minorDiameterMm)} mm',
      if (spec.taperRatio != null) 'Taper: ${spec.taperRatio}',
    ];
    return parts.join(' | ');
  }

  static String _normalizeQuery(String raw) => raw
      .trim()
      .toLowerCase()
      .replaceAll('×', 'x')
      .replaceAll(',', '.')
      .replaceAll(RegExp(r'\s+'), ' ');

  static String _formatCompact(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
