import 'package:flutter/material.dart';

/// Modern 2026 Learnova Design Tokens — dynamically switches between
/// Porcelain Light and Obsidian Midnight Dark when [isDark] is toggled.
class AppColor {
  /// Synchronized by [LearnovaApp] whenever [themeModeProvider] updates.
  static bool isDark = false;

  // Primary Brand Palette — Electric Indigo & Obsidian Midnight
  static const Color primary = Color(0xFF4F46E5); // Electric Indigo
  static const Color primaryDark = Color(0xFF0B0F19); // Obsidian Midnight
  static const Color primaryLight = Color(0xFF6366F1); // Luminous Iris
  static Color get primarySubtle =>
      isDark ? const Color(0xFF1E2547) : const Color(0xFFEEF2FF);

  // Secondary Accent — Cyber Emerald Mint
  static const Color accent = Color(0xFF10B981); // Cyber Emerald
  static Color get accentLight =>
      isDark ? const Color(0xFF0F2E26) : const Color(0xFFECFDF5);
  static const Color accentSecondary = Color(0xFF059669); // Deep Emerald

  // Architectural Canvas & Bento Surfaces (Dark-Mode Adaptive)
  static Color get background =>
      isDark ? const Color(0xFF0B0F19) : const Color(0xFFF4F6FA);
  static Color get surface =>
      isDark ? const Color(0xFF131B2E) : const Color(0xFFFFFFFF);
  static Color get surfaceLight =>
      isDark ? const Color(0xFF1A243B) : const Color(0xFFEEF2F7);
  static const Color surfaceDarkElevated = Color(0xFF151C2C);
  static Color get cardBg =>
      isDark ? const Color(0xFF131B2E) : const Color(0xFFFFFFFF);
  static Color get cardBorder =>
      isDark ? const Color(0xFF25324D) : const Color(0xFFE2E8F0);

  // Semantic Status Tokens
  static const Color mastered = Color(0xFF10B981); // Verified Emerald
  static Color get masteredLight =>
      isDark ? const Color(0xFF0F2E26) : const Color(0xFFD1FAE5);
  static const Color strong = Color(0xFF6366F1); // Electric Indigo
  static const Color needsImprovement = Color(0xFFF59E0B); // Refined Amber
  static const Color missing = Color(0xFFF43F5E); // Modern Coral Rose
  static Color get missingLight =>
      isDark ? const Color(0xFF3A1622) : const Color(0xFFFFE4E6);
  static const Color warning = Color(0xFFF59E0B);
  static Color get warningLight =>
      isDark ? const Color(0xFF332610) : const Color(0xFFFEF3C7);
  static const Color info = Color(0xFF0EA5E9); // Sky Cyan
  static Color get infoLight =>
      isDark ? const Color(0xFF102A3E) : const Color(0xFFE0F2FE);

  // Role & Skeleton Tokens
  static const Color recruiterAccent = Color(0xFF0D9488);
  static Color get recruiterSubtle =>
      isDark ? const Color(0xFF0F2D2B) : const Color(0xFFCCFBF1);
  static const Color adminAccent = Color(0xFF7C3AED);
  static Color get adminSubtle =>
      isDark ? const Color(0xFF231942) : const Color(0xFFEDE9FE);
  static Color get shimmerBase =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get shimmerHighlight =>
      isDark ? const Color(0xFF334155) : const Color(0xFFF8FAFC);

  // Crisp Adaptive Text Hierarchy
  static Color get textPrimary =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color get textSecondary =>
      isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
  static Color get textMuted =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF94A3B8);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Structural & Decorative
  static Color get chipBackground =>
      isDark ? const Color(0xFF1A243B) : const Color(0xFFEEF2F7);
  static Color get divider =>
      isDark ? const Color(0xFF25324D) : const Color(0xFFE2E8F0);
  static const Color shadow = Color(0x140F172A);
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

  static LinearGradient get cardGradient => LinearGradient(
    colors: isDark
        ? const [Color(0xFF131B2E), Color(0xFF0F172A)]
        : const [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}
