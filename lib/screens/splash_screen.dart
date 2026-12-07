import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/enma_colors.dart';
import '../theme/enma_typography.dart';
import '../widgets/enma_logo.dart';
import 'main_shell.dart';

/// Clean branded splash screen displaying the ENMA wordmark before revealing the app.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.holdDuration = const Duration(milliseconds: 850)});

  final Duration holdDuration;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )..forward();

    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _navTimer = Timer(widget.holdDuration, () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 300),
          pageBuilder: (_, _, _) => const MainShell(),
          transitionsBuilder: (_, animation, _, child) => FadeTransition(
            opacity: animation,
            child: child,
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EnmaColors.background,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(
            scale: _scale,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const EnmaLogo(fontSize: 42),
                const SizedBox(height: 10),
                Text(
                  'RUN TRACKER',
                  style: EnmaTypography.statLabel(
                    color: EnmaColors.textSecondary,
                  ).copyWith(letterSpacing: 3.0),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
