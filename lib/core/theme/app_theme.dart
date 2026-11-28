import 'package:flutter/material.dart';

/// VyaparVoice official brand palette and Material 3 theme configuration.
class VyaparColors {
  VyaparColors._();

  static const Color forestEmerald = Color(0xFF145A46);
  static const Color forestEmeraldDark = Color(0xFF0E4132);
  static const Color warmIvory = Color(0xFFF7F5EC);
  static const Color softMint = Color(0xFFDCEFE6);
  static const Color softMintLight = Color(0xFFEEF7F2);
  static const Color charcoal = Color(0xFF1F2933);
  static const Color slateMuted = Color(0xFF52606D);
  static const Color harvestAmber = Color(0xFFE6A23C);
  static const Color amberSurface = Color(0xFFFFF6E5);
  static const Color successGreen = Color(0xFF238653);
  static const Color successSurface = Color(0xFFE6F6ED);
  static const Color errorRed = Color(0xFFC83E45);
  static const Color errorSurface = Color(0xFFFDECEC);
  static const Color cardBorder = Color(0xFFE2E6DC);
  static const Color pureWhite = Color(0xFFFFFFFF);
}

class VyaparTheme {
  VyaparTheme._();

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: VyaparColors.forestEmerald,
      brightness: Brightness.light,
      primary: VyaparColors.forestEmerald,
      onPrimary: Colors.white,
      secondary: VyaparColors.harvestAmber,
      onSecondary: VyaparColors.charcoal,
      surface: VyaparColors.warmIvory,
      onSurface: VyaparColors.charcoal,
      error: VyaparColors.errorRed,
      onError: Colors.white,
      primaryContainer: VyaparColors.softMint,
      onPrimaryContainer: VyaparColors.forestEmeraldDark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: VyaparColors.warmIvory,
      appBarTheme: const AppBarTheme(
        backgroundColor: VyaparColors.warmIvory,
        foregroundColor: VyaparColors.charcoal,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: VyaparColors.pureWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: VyaparColors.cardBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: VyaparColors.forestEmerald,
          foregroundColor: Colors.white,
          minimumSize: const Size(120, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: VyaparColors.charcoal,
          minimumSize: const Size(100, 52),
          side: const BorderSide(color: VyaparColors.cardBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: VyaparColors.pureWhite,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: VyaparColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: VyaparColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: VyaparColors.forestEmerald,
            width: 2,
          ),
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          color: VyaparColors.charcoal,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          color: VyaparColors.charcoal,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          color: VyaparColors.charcoal,
          fontSize: 16,
          height: 1.4,
        ),
        bodyMedium: TextStyle(
          color: VyaparColors.slateMuted,
          fontSize: 14,
          height: 1.4,
        ),
      ),
    );
  }
}

