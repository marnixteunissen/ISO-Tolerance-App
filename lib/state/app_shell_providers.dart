import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Top-level navigation tabs inside [AppShell].
enum AppTab { fits, threads, wear }

/// Riverpod provider holding the active [AppTab] so screens (e.g. Fits ↔ Wear)
/// can hand off seamlessly without duplicating navigation state.
final activeTabProvider = NotifierProvider<ActiveTabNotifier, AppTab>(
  ActiveTabNotifier.new,
);

class ActiveTabNotifier extends Notifier<AppTab> {
  @override
  AppTab build() => AppTab.fits;

  void select(AppTab tab) {
    state = tab;
  }
}
