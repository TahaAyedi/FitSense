import 'package:flutter/material.dart';

class AppColors {
  // Theme toggle: false = dark (default), true = bright
  static final ValueNotifier<bool> isBright = ValueNotifier<bool>(false);

  // 🌙 Dark Theme Colors
  // --------------------------------------------------------------------------
  // Base Colors
  static const Color primaryDark = Color(0xFF12264D);
  static const Color surfaceDark = Color(0xFF0C182B);
  static const Color textLight = Color(0xFFE5F1F0);

  // Accent Colors (Shared)
  static const Color accentGreen = Color(0xFF00FF87);
  static const Color accentCyan = Color(0xFF38B4BC);
  static const Color accentBlue = Color(0xFF2AADDB); // Used in Dark CTA

  // Dark Gradients (kept as const)
  static const LinearGradient _backgroundGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, surfaceDark],
  );

  static const LinearGradient _ctaGradientDark = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [accentGreen, accentBlue],
  );

  // ☀️ Bright Theme Colors
  // --------------------------------------------------------------------------
  // Base Colors
  static const Color primaryLight = Color(0xFFF1F4F9); // Light background/main
  static const Color surfaceLight = Color(0xFFFFFFFF); // Pure white surfaces
  static const Color textDark = Color(0xFF1E2838); // Dark text for contrast

  // Accent Color for light CTA
  static const Color accentWhite = Color(0xFFFFFFFF);

  // Bright Gradients
  static const LinearGradient _backgroundGradientLight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryLight, surfaceLight],
  );

  static const LinearGradient _ctaGradientLight = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [accentGreen, accentWhite],
  );

  // ---------------------- Dynamic (public) getters ---------------------------

  // Returns the appropriate background gradient depending on the theme flag
  static LinearGradient get backgroundGradient =>
      isBright.value ? _backgroundGradientLight : _backgroundGradientDark;

  // CTA gradient depending on theme
  static LinearGradient get ctaGradient =>
      isBright.value ? _ctaGradientLight : _ctaGradientDark;

  // Base colors depending on theme
  static Color get primary => isBright.value ? primaryLight : primaryDark;
  static Color get surface => isBright.value ? surfaceLight : surfaceDark;
  static Color get textColor => isBright.value ? textDark : textLight;

  // Keep existing accent names for compatibility
  static Color get accentBlueColor => accentBlue;
  static Color get accentCyanColor => accentCyan;
  static Color get accentGreenColor => accentGreen;
}