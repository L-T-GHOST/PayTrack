import 'package:flutter/material.dart';

/// Central color palette sampled from the PayTrack designs.
/// Keep every screen referencing these constants so the app stays visually
/// consistent instead of hardcoding one-off colors per widget.
class AppColors {
  AppColors._();

  // Backgrounds
  static const Color background = Color(0xFF121214);
  static const Color surface = Color(0xFF1B1B1F);
  static const Color surfaceElevated = Color(0xFF222226);
  static const Color inputFill = Color(0xFF19191C);

  // Borders / dividers
  static const Color border = Color(0xFF2A2A30);
  static const Color divider = Color(0xFF26262B);

  // Brand gold
  static const Color gold = Color(0xFFF3B94C);
  static const Color goldDark = Color(0xFFC98F2E);
  static const Color goldMuted = Color(0xFF4C3D1F);

  // Status colors
  static const Color green = Color(0xFF4ADE80);
  static const Color red = Color(0xFFF0625F);
  static const Color amber = Color(0xFFF2A93B);

  // Text
  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFF9A9AA2);
  static const Color textTertiary = Color(0xFF6E6E76);
}
