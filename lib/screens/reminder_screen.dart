import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// The "ARRE BOSS!" dramatic-pause reminder from the design.
///
/// This is the Flutter preview of the experience. The real in-Instagram
/// overlay is native (Kotlin) and mirrors this copy and look; see Phase 2/5.
class ReminderScreen extends StatefulWidget {
  final int seconds;
  const ReminderScreen({super.key, this.seconds = 30});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen>
    with SingleTickerProviderStateMixin {
  late int _left = widget.seconds;
  Timer? _timer;
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  bool get _done => _left <= 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        HapticFeedback.lightImpact();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _enter.dispose();
    super.dispose();
  }

  Animation<double> _stagger(double from, double to) => CurvedAnimation(
        parent: _enter,
        curve: Interval(from, to, curve: Curves.easeOutCubic),
      );

  Widget _reveal(double from, double to, Widget child) {
    final a = _stagger(from, to);
    return FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: a.drive(Tween(begin: const Offset(0, .15), end: Offset.zero)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mm = (_left ~/ 60).toString().padLeft(2, '0');
    final ss = (_left % 60).toString().padLeft(2, '0');

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.night,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1B1038), Color(0xFF35206B), Color(0xFF5A2F7E)],
            ),
          ),
          child: Stack(
            children: [
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 190,
                child: CustomPaint(painter: _SkylinePainter()),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 28),
                      ),
                    ),
                    const Spacer(flex: 1),
                    _reveal(0, .5, const _Clapper()),
                    const SizedBox(height: 22),
                    _reveal(
                      .15,
                      .65,
                      const Text(
                        'ARRE BOSS!',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          color: AppColors.gold,
                          letterSpacing: .5,
                          shadows: [
                            Shadow(color: Color(0x88F5A524), blurRadius: 18),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _reveal(
                      .3,
                      .8,
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 36),
                        child: Text(
                          'Yeh scene hum pehle\nbhi dekh chuke hain!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            fontStyle: FontStyle.italic,
                            color: Colors.white,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _reveal(
                      .4,
                      .9,
                      Text(
                        'Plot twist: Aaj tum apni\npeace choose karoge.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withValues(alpha: .85),
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    _reveal(.5, 1, _timerBox(mm, ss)),
                    const SizedBox(height: 22),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: _done
                          ? Padding(
                              key: const ValueKey('done'),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 48),
                              child: SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.gold,
                                    foregroundColor: AppColors.night,
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                  child: const Text(
                                    'Back to calm',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : Text(
                              key: const ValueKey('wait'),
                              'Your next chapter starts now. ❤️',
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.white.withValues(alpha: .9),
                              ),
                            ),
                    ),
                    const Spacer(flex: 2),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _timerBox(String mm, String ss) {
    return Container(
      width: 250,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: .22)),
      ),
      child: Column(
        children: [
          Text(
            '$mm:$ss',
            style: const TextStyle(
              fontSize: 54,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.05,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _done ? 'Scene complete' : 'Take a dramatic pause',
            style: TextStyle(
              fontSize: 14.5,
              color: Colors.white.withValues(alpha: .85),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clapperboard with an angled striped arm.
class _Clapper extends StatelessWidget {
  const _Clapper();

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -.1,
      child: SizedBox(
        width: 150,
        height: 122,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              top: 30,
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF2A2540),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(10),
                  ),
                  border: Border.all(color: const Color(0xFF4A4468), width: 2),
                ),
                child: Text(
                  'ACTION!',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: AppColors.gold.withValues(alpha: .55),
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 18,
              left: 0,
              right: 0,
              height: 22,
              child: const _Stripes(),
            ),
            Positioned(
              top: -8,
              left: 0,
              right: 0,
              height: 24,
              child: Transform.rotate(
                angle: -.2,
                alignment: Alignment.bottomLeft,
                child: const _Stripes(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stripes extends StatelessWidget {
  const _Stripes();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: const CustomPaint(painter: _StripePainter()),
    );
  }
}

class _StripePainter extends CustomPainter {
  const _StripePainter();

  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF14101F));
    final p = Paint()..color = const Color(0xFFF2EEFF);
    for (var x = -s.height; x < s.width; x += 30) {
      final path = Path()
        ..moveTo(x, s.height)
        ..lineTo(x + 14, s.height)
        ..lineTo(x + 14 + s.height * .8, 0)
        ..lineTo(x + s.height * .8, 0)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Night-city silhouette with a few lit windows and a sunset glow.
class _SkylinePainter extends CustomPainter {
  const _SkylinePainter();

  @override
  void paint(Canvas canvas, Size s) {
    // glow behind the buildings
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00FF7AA8), Color(0x88D4558A)],
        ).createShader(Offset.zero & s),
    );

    final rnd = math.Random(11); // fixed seed: same skyline every time
    final body = Paint()..color = const Color(0xFF150B2B);
    final window = Paint()..color = const Color(0xFFFFD27A);

    var x = -6.0;
    while (x < s.width) {
      final w = 24 + rnd.nextInt(28).toDouble();
      final h = 50 + rnd.nextInt(110).toDouble();
      final top = s.height - h;
      canvas.drawRect(Rect.fromLTWH(x, top, w, h), body);

      for (var wy = top + 10; wy < s.height - 10; wy += 14) {
        for (var wx = x + 5; wx < x + w - 6; wx += 9) {
          if (rnd.nextDouble() < .18) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 3.5, 5), window);
          }
        }
      }
      x += w + 2;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
