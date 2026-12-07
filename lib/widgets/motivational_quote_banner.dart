import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';

/// Rotating motivational quote banner shown under the Start button.
class MotivationalQuoteBanner extends StatefulWidget {
  const MotivationalQuoteBanner({super.key});

  @override
  State<MotivationalQuoteBanner> createState() =>
      _MotivationalQuoteBannerState();
}

class _MotivationalQuoteBannerState extends State<MotivationalQuoteBanner> {
  static const List<String> _quotes = [
    'Run today, thank yourself tomorrow.',
    'Every kilometer builds the engine.',
    'Start slow, finish relentless.',
    'No shortcuts. Just miles.',
    'Earn your pace, one stride at a time.',
  ];

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted) return;
      setState(() {
        _index = (_index + 1) % _quotes.length;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: EnmaColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(EnmaColors.cardRadius),
        border: Border.all(color: EnmaColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 20,
            decoration: BoxDecoration(
              color: EnmaColors.accent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: child,
              ),
              child: Align(
                key: ValueKey(_index),
                alignment: Alignment.centerLeft,
                child: Text(
                  _quotes[_index],
                  style: EnmaTypography.body(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: EnmaColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
