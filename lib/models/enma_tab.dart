import 'package:material_ui/material_ui.dart';

/// Top-level bottom navigation tabs for ENMA.
enum EnmaTab {
  record(label: 'RECORD', icon: Icons.fiber_manual_record_rounded),
  history(label: 'HISTORY', icon: Icons.route_rounded),
  stats(label: 'STATS', icon: Icons.bar_chart_rounded),
  profile(label: 'PROFILE', icon: Icons.person_rounded);

  const EnmaTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
