import 'package:flutter/material.dart';
import '../widgets/unstalk_logo.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, _, _) => const OnboardingScreen(),
          transitionsBuilder: (_, anim, _, child) =>
              FadeTransition(opacity: anim, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logoAnim = CurvedAnimation(
      parent: _c,
      curve: const Interval(0, .45, curve: Curves.easeOutBack),
    );
    final textAnim = CurvedAnimation(
      parent: _c,
      curve: const Interval(.3, .7, curve: Curves.easeOut),
    );

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7A53D6), Color(0xFF5B34B8), Color(0xFF8E6BE6)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -80,
              left: -60,
              child: _glow(280, .10),
            ),
            Positioned(
              bottom: -120,
              right: -80,
              child: _glow(340, .12),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: logoAnim,
                    child: FadeTransition(
                      opacity: logoAnim.drive(Tween(begin: 0.0, end: 1.0)),
                      child: const UnstalkLogo(size: 120, onDark: true),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FadeTransition(
                    opacity: textAnim,
                    child: SlideTransition(
                      position: textAnim.drive(
                        Tween(begin: const Offset(0, .3), end: Offset.zero),
                      ),
                      child: Text(
                        'Breathe, pause,\nprotect your peace.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: .85),
                          fontSize: 18,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 70,
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 130,
                    height: 4,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (_, _) => LinearProgressIndicator(
                        value: _c.value,
                        backgroundColor: Colors.white.withValues(alpha: .22),
                        valueColor: const AlwaysStoppedAnimation(Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glow(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: alpha),
        ),
      );
}
