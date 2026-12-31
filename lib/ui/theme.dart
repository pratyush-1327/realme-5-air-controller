import 'package:flutter/material.dart';

/// Pure-AMOLED Deepsea Blue design tokens inspired by ashishsnair/Realme-T310-X
/// and tailored exclusively to the Deepsea Blue realme Buds Air 5.
class AppColors {
  AppColors._();

  static const Color bg = Color(0xFF000000);
  static const Color card = Color(0xFF151515);
  static const Color cardInner = Color(0xFF1F1F1F);
  static const Color cardDeep = Color(0xFF0D0D11);
  static const Color border = Color(0x0DFFFFFF);
  static const Color divider = Color(0x14FFFFFF);

  static const Color text = Color(0xFFF5F5F7);
  static const Color muted = Color(0xFF8A8A8E);
  static const Color mutedDim = Color(0xFF5C5C60);

  // Deepsea Blue accent family
  static const Color bluePrimary = Color(0xFF8DB4F0);
  static const Color blueBright = Color(0xFF4C8DF6);
  static const Color blueInk = Color(0xFF09111E);
  static const Color blueTrack = Color(0xFF172B49);
  static const Color bluePillBg = Color(0xFF13253E);
  static const Color bluePillBorder = Color(0x338DB4F0);

  static const Color warn = Color(0xFFF59E0B);
  static const Color warnBg = Color(0xFF332712);
  static const Color warnText = Color(0xFFFDE68A);

  static const Color err = Color(0xFFFF453A);
  static const Color errBg = Color(0xFF3B1C1C);
  static const Color errText = Color(0xFFFCA5A5);

  static const Color circleIdle = Color(0xFF2B2D34);
  static const Color switchOffTrack = Color(0xFF2C2C2E);
  static const Color switchOffThumb = Color(0xFF8E8E93);
}

class AppText {
  AppText._();

  static const String mono = 'monospace';

  static const TextStyle heroBrand = TextStyle(
    fontFamily: mono,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: Color(0xFF98989E),
    letterSpacing: 0.4,
    height: 1.1,
  );

  static const TextStyle heroTitle = TextStyle(
    fontFamily: mono,
    fontSize: 52,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    letterSpacing: -1.6,
    height: 1.02,
  );

  static const TextStyle cardTitle = TextStyle(
    fontFamily: mono,
    fontSize: 16.5,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    letterSpacing: -0.2,
  );

  static const TextStyle sectionCaps = TextStyle(
    fontFamily: mono,
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    color: AppColors.muted,
    letterSpacing: 0.9,
  );

  static const TextStyle rowLabel = TextStyle(
    fontFamily: mono,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  static const TextStyle rowDesc = TextStyle(
    fontSize: 12.2,
    color: AppColors.muted,
    height: 1.38,
  );

  static const TextStyle monoMeta = TextStyle(
    fontFamily: mono,
    fontSize: 11.5,
    color: AppColors.muted,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      surface: AppColors.bg,
      primary: AppColors.blueBright,
      secondary: AppColors.bluePrimary,
      onPrimary: AppColors.blueInk,
      onSurface: AppColors.text,
      error: AppColors.err,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
  );
}
