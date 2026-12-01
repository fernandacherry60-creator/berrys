import 'package:flutter/material.dart';

/// Logo oficial proporcionado por la dueña. Se usa el mismo archivo en
/// pantalla de inicio, acceso y espacios compactos de la aplicación.
class QualyxLogo extends StatelessWidget {
  final double size;
  final bool showText;
  const QualyxLogo({super.key, this.size = 112, this.showText = true});

  @override
  Widget build(BuildContext context) {
    final logo = Image.asset(
      'assets/branding/qualyx-logo.webp',
      width: size * 1.55,
      height: size * 1.42,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );

    if (showText) return logo;

    // Para espacios cuadrados se muestra el emblema de frutas del MISMO
    // logo oficial, sin dibujar ni sustituirlo por otra marca.
    return SizedBox(
      width: size,
      height: size,
      child: ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: 0.56,
          child: logo,
        ),
      ),
    );
  }
}
