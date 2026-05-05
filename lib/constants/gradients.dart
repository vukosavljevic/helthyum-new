import 'package:flutter/material.dart';
import 'colors.dart';

/// Backwards-compatible API: every gradient now renders as a calm,
/// near-flat neutral surface. Existing screens that pass these values into
/// a `gradient:` field continue to work, but the rainbow look is gone.
class AppGradients {
  static const LinearGradient mainBackground = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.background,
      AppColors.background,
    ],
  );

  static LinearGradient getGlassmorphicGradient({double opacity = 0.04}) {
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Colors.white.withOpacity(opacity),
        Colors.white.withOpacity(opacity * 0.6),
      ],
    );
  }
}
