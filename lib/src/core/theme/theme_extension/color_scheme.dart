import 'package:flutter/material.dart';

/// Modern 2026 Learnova Design Tokens — Obsidian Midnight, Electric Indigo,
/// and Cyber Emerald Mint on a Cool Porcelain architectural canvas.
class AppColor {
  // Primary Brand Palette — Electric Indigo & Obsidian Midnight
  static const Color primary = Color(0xFF4F46E5); // Electric Indigo
  static const Color primaryDark = Color(0xFF0B0F19); // Obsidian Midnight
  static const Color primaryLight = Color(0xFF6366F1); // Luminous Iris
  static const Color primarySubtle = Color(0xFFEEF2FF); // Soft Indigo Wash

  // Secondary Accent — Cyber Emerald Mint
  static const Color accent = Color(0xFF10B981); // Cyber Emerald
  static const Color accentLight = Color(0xFFECFDF5); // Soft Mint Wash
  static const Color accentSecondary = Color(0xFF059669); // Deep Emerald

  // Architectural Canvas & Bento Surfaces
  static const Color background = Color(0xFFF4F6FA); // Cool Porcelain Canvas
  static const Color surface = Color(0xFFFFFFFF); // Pure White Surface
  static const Color surfaceLight = Color(0xFFEEF2F7); // Cool Mist Input/Pill
  static const Color surfaceDarkElevated = Color(0xFF151C2C); // Dark Bento Card
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color cardBorder = Color(0xFFE2E8F0); // 1px Crisp Hairline

  // Semantic Status Tokens
  static const Color mastered = Color(0xFF059669); // Verified Emerald
  static const Color masteredLight = Color(0xFFD1FAE5);
  static const Color strong = Color(0xFF4F46E5); // Electric Indigo
  static const Color needsImprovement = Color(0xFFF59E0B); // Refined Amber
  static const Color missing = Color(0xFFF43F5E); // Modern Coral Rose
  static const Color missingLight = Color(0xFFFFE4E6);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF0EA5E9); // Sky Cyan
  static const Color infoLight = Color(0xFFE0F2FE);

  // Role & Skeleton Tokens
  static const Color recruiterAccent = Color(0xFF0D9488);
  static const Color recruiterSubtle = Color(0xFFCCFBF1);
  static const Color adminAccent = Color(0xFF7C3AED);
  static const Color adminSubtle = Color(0xFFEDE9FE);
  static const Color shimmerBase = Color(0xFFE2E8F0);
  static const Color shimmerHighlight = Color(0xFFF8FAFC);

  // Crisp Slate Text Hierarchy
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Structural & Decorative
  static const Color chipBackground = Color(0xFFEEF2F7);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color shadow = Color(0x0D0F172A); // Soft modern ambient shadow
  static const Color glowIndigo = Color(0x334F46E5);
  static const Color transparent = Colors.transparent;

  // Signature Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFF10B981), Color(0xFF06B6D4)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF0B0F19), Color(0xFF1E1B4B), Color(0xFF312E81)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

extension ColorValuesExt on Color {
  Color withAlphaValue(double alpha) {
    return withValues(alpha: alpha);
  }
}
