import 'package:flutter/material.dart';

class LFColors {
  // Legacy aliases (kept so existing screens compile)
  static const Color mainBackground = AppColors.background;
  static const Color mainGreen = AppColors.background;
  static const Color buttonBackground = AppColors.accent;
}

class AppColors {
  // Surfaces (light)
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFAFAFA);
  static const Color surfaceAlt = Color(0xFFF3F4F6);

  // Borders / dividers
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderSubtle = Color(0x14000000);

  // Text
  static const Color textPrimary = Color(0xFF111418);
  static const Color textSecondary = Color(0xFF5F6470);
  static const Color textTertiary = Color(0xFF9AA0A6);

  // Single accent (used sparingly)
  static const Color accent = Color(0xFF2563EB);
  static const Color accentSubtle = Color(0x142563EB);

  // Semantic (used sparingly)
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
}
