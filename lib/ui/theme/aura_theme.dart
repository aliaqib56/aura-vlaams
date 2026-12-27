import 'package:flutter/material.dart';

class AuraColors {
  const AuraColors._();

  static const Color bgDark = Color(0xFF070B12);
  static const Color surfaceDark = Color(0xFF0F1624);
  static const Color cardDark = Color(0xFF151F32);
  static const Color borderDark = Color(0xFF24324D);

  static const Color bgLight = Color(0xFFF4F7FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFEEF3FA);
  static const Color borderLight = Color(0xFFD5DFEE);

  static const Color auraTeal = Color(0xFF18D2B4);
  static const Color auraTealDeep = Color(0xFF0D9488);
  static const Color flandersGold = Color(0xFFF5B74F);
  static const Color flandersGoldDeep = Color(0xFFD97706);
  static const Color skyCyan = Color(0xFF38BDF8);
  static const Color auraViolet = Color(0xFFA78BFA);
  static const Color softCoral = Color(0xFFFB7185);
  static const Color emeraldOk = Color(0xFF34D399);
}

class AuraTheme {
  const AuraTheme._();

  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: AuraColors.auraTeal,
      secondary: AuraColors.flandersGold,
      tertiary: AuraColors.skyCyan,
      surface: AuraColors.surfaceDark,
      error: AuraColors.softCoral,
      onPrimary: Color(0xFF041311),
      onSecondary: Color(0xFF1B1203),
      onSurface: Color(0xFFF1F5F9),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: AuraColors.bgDark,
      cardColor: AuraColors.cardDark,
      dividerColor: AuraColors.borderDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFFF8FAFC),
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: Color(0xFFF8FAFC),
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFFF1F5F9),
        ),
        bodyMedium: TextStyle(
          fontSize: 14.5,
          height: 1.45,
          color: Color(0xFFCBD5E1),
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: Color(0xFF94A3B8),
        ),
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: AuraColors.auraTealDeep,
      secondary: AuraColors.flandersGoldDeep,
      tertiary: Color(0xFF0284C7),
      surface: AuraColors.surfaceLight,
      error: Color(0xFFE11D48),
      onPrimary: Colors.white,
      onSecondary: Colors.white,
      onSurface: Color(0xFF0F172A),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: AuraColors.bgLight,
      cardColor: AuraColors.surfaceLight,
      dividerColor: AuraColors.borderLight,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: Color(0xFF0F172A),
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: Color(0xFF0F172A),
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
        bodyMedium: TextStyle(
          fontSize: 14.5,
          height: 1.45,
          color: Color(0xFF334155),
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: Color(0xFF64748B),
        ),
      ),
    );
  }
}
