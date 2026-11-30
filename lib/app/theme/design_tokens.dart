import 'package:flutter/material.dart';

/// Core VyaparVoice brand color tokens aligned to the 3 reference UI boards.
class VyaparColors {
  VyaparColors._();

  // Brand Core
  static const Color deepTeal = Color(0xFF064E50);
  static const Color darkTeal = Color(0xFF043D40);
  static const Color tangerineOrange = Color(0xFFFF861A);
  static const Color tangerineDark = Color(0xFFE06D08);
  static const Color softCream = Color(0xFFFFF9EF);
  static const Color freshGreen = Color(0xFF32A879);
  static const Color lightAqua = Color(0xFFD8F0EA);
  static const Color lightBlue = Color(0xFFEAF4F8);
  static const Color charcoal = Color(0xFF263238);
  static const Color white = Color(0xFFFFFFFF);

  // Semantic
  static const Color success = Color(0xFF16865B);
  static const Color successSurface = Color(0xFFE5F6EE);
  static const Color warning = Color(0xFFE6A12A);
  static const Color warningSurface = Color(0xFFFFF5E2);
  static const Color error = Color(0xFFD94747);
  static const Color errorSurface = Color(0xFFFDECEC);

  // Neutrals & Compatibility Aliases
  static const Color slateMuted = Color(0xFF546E7A);
  static const Color borderLight = Color(0xFFE5E2D8);
  static const Color divider = Color(0xFFECE9E0);

  // Backwards-compatible aliases for Phase 1 voice widgets
  static const Color forestEmerald = deepTeal;
  static const Color forestEmeraldDark = darkTeal;
  static const Color warmIvory = softCream;
  static const Color softMint = lightAqua;
  static const Color softMintLight = Color(0xFFEAF7F3);
  static const Color harvestAmber = warning;
  static const Color amberSurface = warningSurface;
  static const Color successGreen = success;
  static const Color errorRed = error;
  static const Color cardBorder = borderLight;
  static const Color pureWhite = white;
}

class VyaparSpacing {
  VyaparSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

class VyaparRadius {
  VyaparRadius._();

  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;
}

class VyaparShadows {
  VyaparShadows._();

  static List<BoxShadow> get card => [
    BoxShadow(
      color: VyaparColors.charcoal.withValues(alpha: 0.055),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> get orangeGlow => [
    BoxShadow(
      color: VyaparColors.tangerineOrange.withValues(alpha: 0.36),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get tealGlow => [
    BoxShadow(
      color: VyaparColors.deepTeal.withValues(alpha: 0.25),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];
}
