import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/enma_tab.dart';
import '../providers/navigation_provider.dart';
import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'record_screen.dart';
import 'stats_screen.dart';

/// Root scaffold hosting the 4 bottom-navigation tabs on a clean white bar.
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const List<Widget> _pages = [
    RecordScreen(),
    HistoryScreen(),
    StatsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTab = ref.watch(navigationProvider);

    return Scaffold(
      backgroundColor: EnmaColors.background,
      body: IndexedStack(
        index: activeTab.index,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: EnmaColors.surface,
          border: Border(
            top: BorderSide(color: EnmaColors.border, width: 1),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: EnmaTab.values.map((tab) {
                final isSelected = tab == activeTab;
                final color = isSelected
                    ? EnmaColors.accent
                    : EnmaColors.textSecondary;

                return Expanded(
                  child: InkWell(
                    onTap: () {
                      if (!isSelected) {
                        HapticFeedback.selectionClick();
                        ref.read(navigationProvider.notifier).selectTab(tab);
                      }
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: isSelected ? 24 : 0,
                          height: 2.5,
                          margin: const EdgeInsets.only(bottom: 5),
                          decoration: BoxDecoration(
                            color: EnmaColors.accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Icon(tab.icon, color: color, size: 22),
                        const SizedBox(height: 3),
                        Text(
                          tab.label,
                          style: EnmaTypography.statLabel(color: color).copyWith(
                            fontSize: 10,
                            letterSpacing: 1.0,
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
