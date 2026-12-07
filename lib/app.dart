import 'package:material_ui/material_ui.dart';

import 'screens/main_shell.dart';
import 'screens/splash_screen.dart';
import 'theme/enma_theme.dart';

/// Root ENMA application widget using the clean light theme.
class EnmaApp extends StatelessWidget {
  const EnmaApp({super.key, this.skipSplash = false});

  final bool skipSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ENMA',
      debugShowCheckedModeBanner: false,
      theme: EnmaTheme.light(),
      themeMode: ThemeMode.light,
      home: skipSplash ? const MainShell() : const SplashScreen(),
    );
  }
}
