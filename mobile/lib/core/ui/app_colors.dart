import 'package:flutter/material.dart';

import 'brand_colors.dart';

class AppColors {
  static const background = Color(0xFF121212);
  static const surface = Color(0xFF1B1B1B);
  static const surface2 = Color(0xFF2C2C2E);
  static const composer = Color(0xFF323234);
  static const assistantBubble = surface2;
  static const outgoingBubble = primaryText;
  static const outgoingInk = Color(0xFF171717);
  static const timestamp = Color(0xFF77777C);
  static const chip = surface2;
  static const swipe = Color(0x1AFFFFFF);

  static const border = Color(0xFF3A3A3C);
  static Color link(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFFA5B4FC)
      : const Color(0xFF434FA8);

  static const accent = Color(0xFFE6E6E9);
  static const primaryText = Color(0xFFF5F5F7);
  static const muted = Color(0xFF929296);
  static const hint = BrandColors.inkMuted;

  // Semantic colors. These meanings are stable across every feature.
  // Contrast-safe dark variants. Light uses the exact brand status tokens.
  static const success = Color(0xFFB8B8B8);
  static const warning = Color(0xFFB8B8B8);
  static const danger = Color(0xFFB8B8B8);
  static const info = muted;
  static const ai = muted;
  static const scan = accent;

  // Compatibility names are neutral, not the retired blue/purple palette.
  static const blue = muted;
  static const indigo = muted;
  static const purple = muted;
  static const orange = warning;
  static const pink = danger;
}
