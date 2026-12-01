import 'package:flutter/material.dart';

/// Outdoorly brand palette.
///
/// Forest emerald + warm amber, over an alpine "ice" background.
class AppColors {
  const AppColors._();

  // ---------------------------------------------------------------------
  // Base surfaces
  // ---------------------------------------------------------------------
  static const Color background = Color(0xFFEBF1FA);
  static const Color surface = Color(0xFFF8FAFC);
  static const Color line = Color(0xFFE2E8F0);

  // ---------------------------------------------------------------------
  // Brand
  // ---------------------------------------------------------------------
  static const Color primaryTeal = Color(0xFF0F766E);
  static const Color tealLight = Color(0xFF0D9488);
  static const Color tealBright = Color(0xFF14A89A);
  static const Color tealDeep = Color(0xFF0A4A47);
  static const Color accentAmber = Color(0xFFF59E0B);

  // ---------------------------------------------------------------------
  // Typography
  // ---------------------------------------------------------------------
  static const Color ink = Color(0xFF0F172A);
  static const Color mute = Color(0xFF64748B);

  // ---------------------------------------------------------------------
  // Soft tinted chips / badges
  // ---------------------------------------------------------------------
  static const Color tintTeal = Color(0xFFD3ECE8);
  static const Color tintTealText = Color(0xFF0A524C);
  static const Color tintAmber = Color(0xFFFDEBC8);
  static const Color tintAmberText = Color(0xFF693700);
  static const Color tintRed = Color(0xFFFBDDE2);
  static const Color tintRedText = Color(0xFF8F1830);
  static const Color tintGrey = Color(0xFFE4EAF1);

  // ---------------------------------------------------------------------
  // Neumorphic shadows
  // ---------------------------------------------------------------------
  /// Shadow cast "down-right" (darker, ambient occlusion).
  static const Color neumorphShadow = Color(0xFF8FA5C4);

  /// Highlight "up-left" (near-white).
  static const Color neumorphHighlight = Color(0xFFFFFFFF);

  // ---------------------------------------------------------------------
  // Category accents (blueprint order)
  // ---------------------------------------------------------------------
  static const List<Color> categoryColors = <Color>[
    Color(0xFF0F766E), // Tenda
    Color(0xFFF59E0B), // Carrier
    Color(0xFF7DB9B1), // Sleeping Bag
    Color(0xFF1F3F46), // Penerangan
    Color(0xFF8FA7B8), // Masak
    Color(0xFFE4C27A), // Accessories
  ];

  // ---------------------------------------------------------------------
  // Gradients
  // ---------------------------------------------------------------------
  static const LinearGradient emeraldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[tealBright, primaryTeal],
  );

  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primaryTeal, tealDeep],
  );
}
