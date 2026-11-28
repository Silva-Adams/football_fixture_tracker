import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Branded launch screen shown briefly before [next] is revealed.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.next,
    this.duration = const Duration(milliseconds: 2500),
  });

  /// The screen to fade into once the splash finishes.
  final Widget next;
  final Duration duration;

  static const String asset = 'assets/images/splash.jpg';

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  // Matches the dark teal of the artwork so letterboxing is invisible.
  static const Color _background = Color(0xFF04141C);

  Timer? _timer;
  bool _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_precached) return;
    _precached = true;
    // Start the timer only once the image is decoded, so users always see
    // the full splash instead of a blank frame.
    precacheImage(const AssetImage(SplashScreen.asset), context)
        .catchError((_) {})
        .whenComplete(_startTimer);
  }

  void _startTimer() {
    if (!mounted) return;
    _timer = Timer(widget.duration, _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => widget.next,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: _background,
      body: SizedBox.expand(
        child: Image(
          image: AssetImage(SplashScreen.asset),
          fit: BoxFit.cover,
          semanticLabel: 'Lost Hikers Gaming & Technology Studio',
        ),
      ),
    );
  }
}
