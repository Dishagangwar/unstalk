import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Shield with a crossed-out eye, plus optional wordmark. Drawn in code so the
/// app needs no image assets.
class UnstalkLogo extends StatelessWidget {
  final double size;
  final bool onDark; // white outline version for the purple splash
  final bool showWordmark;

  const UnstalkLogo({
    super.key,
    this.size = 90,
    this.onDark = false,
    this.showWordmark = true,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = onDark ? Colors.white : AppColors.primaryDark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size * 1.1,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(size, size * 1.1),
                painter: _ShieldPainter(onDark: onDark),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: size * 0.04),
                child: Icon(
                  Icons.visibility_off_rounded,
                  size: size * 0.46,
                  color: onDark ? Colors.white : Colors.white,
                ),
              ),
            ],
          ),
        ),
        if (showWordmark) ...[
          SizedBox(height: size * 0.08),
          Text(
            'Unstalk',
            style: TextStyle(
              fontSize: size * 0.5,
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: textColor,
              height: 1.1,
            ),
          ),
        ],
      ],
    );
  }
}

class _ShieldPainter extends CustomPainter {
  final bool onDark;
  _ShieldPainter({required this.onDark});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final path = Path()
      ..moveTo(w * .5, 0)
      ..cubicTo(w * .62, h * .09, w * .80, h * .13, w * .94, h * .15)
      ..lineTo(w * .94, h * .5)
      ..cubicTo(w * .94, h * .76, w * .72, h * .93, w * .5, h)
      ..cubicTo(w * .28, h * .93, w * .06, h * .76, w * .06, h * .5)
      ..lineTo(w * .06, h * .15)
      ..cubicTo(w * .20, h * .13, w * .38, h * .09, w * .5, 0)
      ..close();

    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: onDark
            ? [const Color(0x55FFFFFF), const Color(0x22FFFFFF)]
            : [const Color(0xFF8A63E0), AppColors.primaryDark],
      ).createShader(Offset.zero & s);
    canvas.drawPath(path, fill);

    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.045
      ..strokeJoin = StrokeJoin.round
      ..color = onDark ? const Color(0xCCFFFFFF) : const Color(0xFFB9A2F0);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _ShieldPainter old) => old.onDark != onDark;
}
