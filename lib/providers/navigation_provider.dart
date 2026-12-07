import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enma_tab.dart';

/// Holds the active bottom navigation tab.
class NavigationNotifier extends Notifier<EnmaTab> {
  @override
  EnmaTab build() => EnmaTab.record;

  void selectTab(EnmaTab tab) {
    if (state != tab) {
      state = tab;
    }
  }
}

final navigationProvider =
    NotifierProvider<NavigationNotifier, EnmaTab>(NavigationNotifier.new);
