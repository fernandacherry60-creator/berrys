import 'package:flutter/material.dart';

/// Apariencia QUALYX. Los colores de estado se mantienen separados de la
/// paleta de marca para no alterar los resultados ni sus indicadores.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFFE83E83); // rosa frambuesa
  static const Color primaryLight = Color(0xFFF36B9F);
  static const Color berry = Color(0xFFB51F62);
  static const Color lime = Color(0xFFA8E629); // verde limón
  static const Color surface = Color(0xFFFFF7FA);
  static const Color card = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF24152B);
  static const Color inkSoft = Color(0xFF756674);
  static const Color line = Color(0xFFF1DCE6);

  // Colores de resultados: se conservan como estaban.
  static const Color ok = Color(0xFF2E7D32);
  static const Color warn = Color(0xFFB26A00);
  static const Color danger = Color(0xFFC62828);
  static const Color okBg = Color(0xFFE3F2E5);
  static const Color warnBg = Color(0xFFFFF3DC);
  static const Color dangerBg = Color(0xFFFDE3E3);

  static const Map<String, Color> cultivo = {
    'Frambuesa': Color(0xFFE83E83),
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
      secondary: AppColors.lime,
      surface: AppColors.surface,
      error: AppColors.danger,
    ),
    scaffoldBackgroundColor: AppColors.surface,
  );

  final rounded = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.line),
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800,
          color: AppColors.ink, letterSpacing: -0.5),
      titleLarge: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800,
          color: AppColors.ink),
      titleMedium: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
          color: AppColors.ink),
      bodyMedium: const TextStyle(fontSize: 15, color: AppColors.ink, height: 1.4),
      bodySmall: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
      labelLarge: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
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
      elevation: 2,
      shadowColor: AppColors.primary.withOpacity(.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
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
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        elevation: 2,
        shadowColor: AppColors.primary.withOpacity(.22),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.lime,
        foregroundColor: AppColors.ink,
        minimumSize: const Size.fromHeight(50),
        elevation: 2,
        shadowColor: AppColors.lime.withOpacity(.25),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size.fromHeight(52),
        side: const BorderSide(color: AppColors.primary, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: AppColors.primary),
    ),
    expansionTileTheme: const ExpansionTileThemeData(
      backgroundColor: Color(0xFFFFF0F6),
      collapsedBackgroundColor: Colors.white,
      iconColor: AppColors.primary,
      collapsedIconColor: AppColors.primary,
      textColor: AppColors.ink,
      collapsedTextColor: AppColors.ink,
      tilePadding: EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
  );
}
