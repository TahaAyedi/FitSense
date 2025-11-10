import 'package:flutter/material.dart';

class AppColors {
  static const Color keppel = Color(0xFF50BCAA);
  static const Color azureWeb = Color(0xFFE5F1F0);
  static const Color verdigris = Color(0xFF38B4BC);
  static const Color spaceCadet = Color(0xFF12264D);
  static const Color processCyan = Color(0xFF2AADDB);

  static const LinearGradient gradientTop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [keppel, azureWeb, verdigris, spaceCadet, processCyan],
  );
}
