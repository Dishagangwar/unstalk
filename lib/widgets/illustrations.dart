import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Gentle up/down float used on the onboarding art.
class Floaty extends StatefulWidget {
  final Widget child;
  final double amplitude;
  const Floaty({super.key, required this.child, this.amplitude = 6});

  @override
  State<Floaty> createState() => _FloatyState();
}

class _FloatyState extends State<Floaty> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, (Curves.easeInOut.transform(_c.value) - .5) * 2 * widget.amplitude),
        child: child,
      ),
      child: widget.child,
    );
  }
}

/// The three onboarding illustrations, drawn with widgets and painters.
class OnboardIllustration extends StatelessWidget {
  final int index;
  const OnboardIllustration({super.key, required this.index});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      height: 270,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 250,
            height: 250,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [Color(0xFFE4D6FB), Color(0xFFEFE6FD)],
              ),
            ),
          ),
          const Positioned(top: 18, left: 22, child: _Dot(10)),
          const Positioned(top: 70, right: 14, child: _Dot(7)),
          Floaty(child: _art()),
        ],
      ),
    );
  }

  Widget _art() {
    switch (index) {
      case 0:
        return const _PersonBlocked();
      case 1:
        return const _Stopwatch();
      default:
        return const _GrowthBars();
    }
  }
}

class _Dot extends StatelessWidget {
  final double size;
  const _Dot(this.size);
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border, width: 2),
        ),
      );
}

LinearGradient get _purpleGrad => const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF9C7BEA), AppColors.primaryDark],
    );

class _PersonBlocked extends StatelessWidget {
  const _PersonBlocked();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      height: 200,
      child: Stack(
        children: [
          Positioned(
            left: 10,
            top: 0,
            child: ShaderMask(
              shaderCallback: (r) => _purpleGrad.createShader(r),
              child: const Icon(Icons.person_rounded, size: 170, color: Colors.white),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF1EAFF),
                border: Border.all(color: AppColors.primaryDark, width: 9),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: .25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.block_rounded, size: 52, color: AppColors.primaryDark),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stopwatch extends StatelessWidget {
  const _Stopwatch();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _ClockPainter()),
          ),
          Positioned(
            right: 4,
            bottom: 8,
            child: Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: _purpleGrad,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: .3),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.pause_rounded, size: 44, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClockPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final c = Offset(s.width / 2 - 6, s.height / 2 + 6);
    final r = s.width * .38;

    // top button
    final knob = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(c.dx, c.dy - r - 14), width: 34, height: 16),
      const Radius.circular(6),
    );
    canvas.drawRRect(knob, Paint()..color = AppColors.primaryDark);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(c.dx, c.dy - r - 4), width: 10, height: 12),
      Paint()..color = AppColors.primaryDark,
    );

    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFF7F2FF));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..color = AppColors.primaryDark,
    );

    final tick = Paint()
      ..color = AppColors.primaryDark
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final p1 = c + Offset(math.sin(a), -math.cos(a)) * (r - 18);
      final p2 = c + Offset(math.sin(a), -math.cos(a)) * (r - 26);
      canvas.drawLine(p1, p2, tick);
    }

    final hand = Paint()
      ..color = AppColors.primaryDark
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c, c + Offset(0, -r * .55), hand); // minute
    canvas.drawLine(c, c + Offset(r * .38, -r * .2), hand); // hour
    canvas.drawCircle(c, 7, Paint()..color = AppColors.primaryDark);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _GrowthBars extends StatelessWidget {
  const _GrowthBars();

  @override
  Widget build(BuildContext context) {
    const heights = [58.0, 92.0, 128.0, 170.0];
    return SizedBox(
      width: 230,
      height: 220,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _ArrowPainter())),
          Positioned(
            left: 20,
            bottom: 14,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final h in heights)
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: Container(
                      width: 38,
                      height: h,
                      decoration: BoxDecoration(
                        gradient: _purpleGrad,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Positioned(
            top: 28,
            left: 14,
            child: Icon(Icons.auto_awesome, size: 22, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary;
    final start = Offset(s.width * .12, s.height * .52);
    final end = Offset(s.width * .92, s.height * .06);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(s.width * .5, s.height * .38, end.dx, end.dy);
    canvas.drawPath(path, p);

    // arrow head
    final head = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(end.dx - 24, end.dy + 4)
      ..lineTo(end.dx - 8, end.dy + 22)
      ..close();
    canvas.drawPath(
      head,
      Paint()
        ..style = PaintingStyle.fill
        ..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
