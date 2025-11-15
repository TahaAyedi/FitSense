import 'package:flutter/material.dart';

class AppColors {
  // Base Colors
  static const Color primaryDark = Color(0xFF12264D);
  static const Color surfaceDark = Color(0xFF0C182B);
  static const Color textLight = Color(0xFFE5F1F0);

  // Accent Colors
  static const Color accentGreen = Color(0xFF00FF87);
  static const Color accentCyan = Color(0xFF38B4BC);
  static const Color accentBlue = Color(0xFF2AADDB);

  // Gradients
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primaryDark, surfaceDark],
  );


  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [accentGreen, accentBlue],
  );
}