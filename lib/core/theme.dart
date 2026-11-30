import 'package:flutter/material.dart';

/// Sistema visual QUALYX. Solo define apariencia; no contiene reglas de negocio.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF246B45);
  static const Color primaryLight = Color(0xFF4B9566);
  static const Color berry = Color(0xFF7B2CBF);
  static const Color surface = Color(0xFFF3F5EE);
  static const Color card = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF202820);
  static const Color inkSoft = Color(0xFF687268);
  static const Color line = Color(0xFFE2E8DC);

  static const Color ok = Color(0xFF2E7D4B);
  static const Color warn = Color(0xFFB7791F);
  static const Color danger = Color(0xFFC62828);
  static const Color okBg = Color(0xFFE4F2E7);
  static const Color warnBg = Color(0xFFFFF4DF);
  static const Color dangerBg = Color(0xFFFDE8E7);

  static const Map<String, Color> cultivo = {
    'Frambuesa': Color(0xFFD6336C),
    'Arandano': Color(0xFF2F5D8A),
    'Zarzamora': Color(0xFF4C3A6E),
    'Fresa': Color(0xFFB01E2E),
  };
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.berry,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.surface,
  );

  final rounded = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.line),
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800,
          color: AppColors.ink, letterSpacing: -0.5),
      titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700,
          color: AppColors.ink),
      titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
          color: AppColors.ink),
      bodyMedium: const TextStyle(fontSize: 15, color: AppColors.ink, height: 1.4),
      bodySmall: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
      labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.ink,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w800,
          color: AppColors.ink),
    ),
    cardTheme: CardThemeData(
      color: AppColors.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.line),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: rounded,
      enabledBorder: rounded,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: AppColors.primary, width: 1.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
    expansionTileTheme: const ExpansionTileThemeData(
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.primary,
      textColor: AppColors.ink,
      collapsedTextColor: AppColors.ink,
      tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 14),
    ),
  );
}
