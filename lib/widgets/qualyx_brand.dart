import 'package:flutter/material.dart';

/// Identidad gráfica oficial QUALYX berries.
class QualyxLogo extends StatelessWidget {
  final double width;
  final double height;

  const QualyxLogo({
    super.key,
    this.width = 280,
    this.height = 258,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/qualyx-logo.webp',
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (context, error, stackTrace) => const SizedBox(
        width: 220,
        height: 100,
        child: Center(
          child: Text(
            'QUALYX BERRIES',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Color(0xFF14532D),
            ),
          ),
        ),
      ),
    );
  }
}
