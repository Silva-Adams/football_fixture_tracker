import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/fixtures/presentation/screens/fixtures_screen.dart';
import 'features/splash/presentation/screens/splash_screen.dart';

void main() {
  // ProviderScope stores the state of every Riverpod provider.
  runApp(const ProviderScope(child: FootballFixtureApp()));
}

class FootballFixtureApp extends StatelessWidget {
  const FootballFixtureApp({super.key, this.showSplash = true});

  /// Whether to show the launch splash before the fixtures screen.
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Football Fixtures',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: showSplash
          ? const SplashScreen(next: FixturesScreen())
          : const FixturesScreen(),
    );
  }
}
