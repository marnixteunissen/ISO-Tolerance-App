import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/threads/threads.dart';

/// Immutable UI state for the Thread Standards reference screen.
class ThreadStandardsState {
  const ThreadStandardsState({
    required this.selectedFamily,
    required this.searchQuery,
    required this.filteredThreads,
    required this.selectedThread,
  });

  final ThreadFamily selectedFamily;
  final String searchQuery;
  final List<ThreadSpec> filteredThreads;
  final ThreadSpec? selectedThread;

  ThreadStandardsState copyWith({
    ThreadFamily? selectedFamily,
    String? searchQuery,
    List<ThreadSpec>? filteredThreads,
    ThreadSpec? Function()? selectedThread,
  }) {
    return ThreadStandardsState(
      selectedFamily: selectedFamily ?? this.selectedFamily,
      searchQuery: searchQuery ?? this.searchQuery,
      filteredThreads: filteredThreads ?? this.filteredThreads,
      selectedThread: selectedThread != null
          ? selectedThread()
          : this.selectedThread,
    );
  }
}

/// Riverpod provider managing thread family filtering, search, and selection.
final threadStandardsProvider =
    NotifierProvider<ThreadStandardsNotifier, ThreadStandardsState>(
      ThreadStandardsNotifier.new,
    );

class ThreadStandardsNotifier extends Notifier<ThreadStandardsState> {
  @override
  ThreadStandardsState build() {
    const initialFamily = ThreadFamily.metricCoarse;
    final items = ThreadCatalog.byFamily(initialFamily);
    final defaultThread = ThreadCatalog.findByDesignation('M8') ?? items.first;
    return ThreadStandardsState(
      selectedFamily: initialFamily,
      searchQuery: '',
      filteredThreads: items,
      selectedThread: defaultThread,
    );
  }

  /// Switches the active thread family and selects the first matching thread.
  void selectFamily(ThreadFamily family) {
    final filtered = ThreadCatalog.search(
      family: family,
      query: state.searchQuery,
    );
    state = state.copyWith(
      selectedFamily: family,
      filteredThreads: filtered,
      selectedThread: () => filtered.isNotEmpty ? filtered.first : null,
    );
  }

  /// Updates the free-text search filter within the active thread family.
  void setSearchQuery(String query) {
    final filtered = ThreadCatalog.search(
      family: state.selectedFamily,
      query: query,
    );
    final currentSelected = state.selectedThread;
    final nextSelected =
        currentSelected != null && filtered.contains(currentSelected)
        ? currentSelected
        : (filtered.isNotEmpty ? filtered.first : null);
    state = state.copyWith(
      searchQuery: query,
      filteredThreads: filtered,
      selectedThread: () => nextSelected,
    );
  }

  /// Selects a specific thread specification for detailed readout.
  void selectThread(ThreadSpec spec) {
    state = state.copyWith(selectedThread: () => spec);
  }
}

/// Formats a thread dimension compactly without trailing zeros (`6.8`, `8.566`, `10`).
String formatThreadMm(double value) {
  if (value == value.roundToDouble()) {
    return value.toInt().toString();
  }
  return value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
}
