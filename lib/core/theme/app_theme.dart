import 'package:flutter/material.dart';

import '../../app/theme/design_tokens.dart';

export '../../app/theme/design_tokens.dart';

class VyaparTheme {
  VyaparTheme._();

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: VyaparColors.deepTeal,
      brightness: Brightness.light,
      primary: VyaparColors.deepTeal,
      onPrimary: VyaparColors.white,
      secondary: VyaparColors.tangerineOrange,
      onSecondary: VyaparColors.white,
      surface: VyaparColors.softCream,
      onSurface: VyaparColors.charcoal,
      error: VyaparColors.error,
      onError: VyaparColors.white,
      primaryContainer: VyaparColors.lightAqua,
      onPrimaryContainer: VyaparColors.darkTeal,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: VyaparColors.softCream,
      appBarTheme: const AppBarTheme(
        backgroundColor: VyaparColors.deepTeal,
        foregroundColor: VyaparColors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: VyaparColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(VyaparRadius.lg),
          side: const BorderSide(color: VyaparColors.borderLight, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: VyaparColors.tangerineOrange,
          foregroundColor: VyaparColors.white,
          minimumSize: const Size(120, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VyaparRadius.md),
          ),
          textStyle: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: VyaparColors.deepTeal,
          minimumSize: const Size(100, 48),
          side: const BorderSide(color: VyaparColors.borderLight, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(VyaparRadius.md),
          ),
          textStyle: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VyaparColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VyaparRadius.md),
          borderSide: const BorderSide(color: VyaparColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VyaparRadius.md),
          borderSide: const BorderSide(color: VyaparColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(VyaparRadius.md),
          borderSide: const BorderSide(color: VyaparColors.deepTeal, width: 2),
        ),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: VyaparColors.charcoal,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.5,
        ),
        headlineSmall: TextStyle(
          color: VyaparColors.charcoal,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        titleLarge: TextStyle(
          color: VyaparColors.charcoal,
          fontWeight: FontWeight.w800,
        ),
        titleMedium: TextStyle(
          color: VyaparColors.charcoal,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          color: VyaparColors.charcoal,
          fontSize: 15.5,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          color: VyaparColors.slateMuted,
          fontSize: 13.5,
          height: 1.4,
        ),
      ),
    );
  }
}
