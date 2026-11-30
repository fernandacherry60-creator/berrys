import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Identidad oficial QUALYX. En pantallas principales utiliza el logo
/// proporcionado por la clienta; en espacios compactos conserva la marca.
class QualyxLogo extends StatelessWidget {
  final double size;
  final bool showText;
  const QualyxLogo({super.key, this.size = 112, this.showText = true});

  @override
  Widget build(BuildContext context) {
    if (showText) {
      return Image.asset(
        'assets/branding/qualyx-logo.webp',
        width: size * 1.55,
        height: size * 1.42,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _QualyxMarkPainter()),
    );
  }
}

class _QualyxMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 120;
    canvas.save();
    canvas.scale(s);
    final green = Paint()..color = const Color(0xFF32834B);
    final red = Paint()..color = const Color(0xFFD94A65);
    final blue = Paint()..color = const Color(0xFF4779B9);
    final purple = Paint()..color = const Color(0xFF71417F);
    final leaf = Path()
      ..moveTo(56, 30)..quadraticBezierTo(28, 5, 18, 23)
      ..quadraticBezierTo(34, 42, 56, 30)..close();
    canvas.drawPath(leaf, green);
    final leaf2 = Path()
      ..moveTo(59, 30)..quadraticBezierTo(77, 2, 99, 15)
      ..quadraticBezierTo(88, 37, 59, 30)..close();
    canvas.drawPath(leaf2, green);
    canvas.drawLine(const Offset(54, 30), const Offset(28, 23),
        Paint()..color = Colors.white.withOpacity(.65)..strokeWidth = 1.4);
    canvas.drawLine(const Offset(61, 30), const Offset(91, 18),
        Paint()..color = Colors.white.withOpacity(.65)..strokeWidth = 1.4);
    void berry(Offset c, Paint p, double r) {
      canvas.drawCircle(c, r, p);
      canvas.drawCircle(c.translate(-r * .28, -r * .3),
          r * .16, Paint()..color = Colors.white.withOpacity(.35));
    }
    berry(const Offset(38, 57), red, 15);
    berry(const Offset(67, 54), blue, 15);
    berry(const Offset(53, 79), purple, 16);
    berry(const Offset(84, 78), red, 13);
    final check = Path()
      ..moveTo(14, 91)..quadraticBezierTo(37, 111, 59, 99)
      ..quadraticBezierTo(77, 88, 103, 45);
    canvas.drawPath(check, Paint()
      ..color = green.color..style = PaintingStyle.stroke
      ..strokeWidth = 7..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QualyxMarkPainter oldDelegate) => false;
}
