import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import 'theme_mode_provider.dart';

/// Signature visual theme palette assigned to each Learnova career track.
/// Switching the active career track smoothly transforms the entire app theme.
class CareerTrackThemePalette {
  final String slug;
  final String label;
  final IconData icon;
  final Color primary;
  final Color primaryDark;
  final Color primaryLight;
  final Color primarySubtle;
  final Color accent;
  final Color accentLight;
  final Color accentSecondary;
  final Color background;
  final LinearGradient primaryGradient;
  final LinearGradient heroGradient;

  const CareerTrackThemePalette({
    required this.slug,
    required this.label,
    required this.icon,
    required this.primary,
    required this.primaryDark,
    required this.primaryLight,
    required this.primarySubtle,
    required this.accent,
    required this.accentLight,
    required this.accentSecondary,
    required this.background,
    required this.primaryGradient,
    required this.heroGradient,
  });

  /// Mobile Application Development — Electric Indigo & Cyber Emerald
  static const CareerTrackThemePalette mobile = CareerTrackThemePalette(
    slug: 'mobile_app_development',
    label: 'Mobile Dev',
    icon: Icons.smartphone_rounded,
    primary: Color(0xFF4F46E5),
    primaryDark: Color(0xFF0B0F19),
    primaryLight: Color(0xFF6366F1),
    primarySubtle: Color(0xFFEEF2FF),
    accent: Color(0xFF10B981),
    accentLight: Color(0xFFECFDF5),
    accentSecondary: Color(0xFF059669),
    background: Color(0xFFF4F6FA),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF0B0F19), Color(0xFF1E1B4B), Color(0xFF312E81)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// AI & Machine Learning — Neural Violet & Cyan Plasma
  static const CareerTrackThemePalette aiMl = CareerTrackThemePalette(
    slug: 'ai_ml',
    label: 'AI & ML',
    icon: Icons.psychology_rounded,
    primary: Color(0xFF7C3AED),
    primaryDark: Color(0xFF120B24),
    primaryLight: Color(0xFF8B5CF6),
    primarySubtle: Color(0xFFF5F3FF),
    accent: Color(0xFF06B6D4),
    accentLight: Color(0xFFECFEFF),
    accentSecondary: Color(0xFF0891B2),
    background: Color(0xFFF6F4FC),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF7C3AED), Color(0xFF9333EA)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF120B24), Color(0xFF3B0764), Color(0xFF5B21B6)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Backend & Cloud Engineering — Deep Ocean Blue & Amber Spark
  static const CareerTrackThemePalette backendCloud = CareerTrackThemePalette(
    slug: 'backend_cloud',
    label: 'Backend & Cloud',
    icon: Icons.cloud_done_rounded,
    primary: Color(0xFF0284C7),
    primaryDark: Color(0xFF081926),
    primaryLight: Color(0xFF0EA5E9),
    primarySubtle: Color(0xFFE0F2FE),
    accent: Color(0xFFF59E0B),
    accentLight: Color(0xFFFFFBEB),
    accentSecondary: Color(0xFFD97706),
    background: Color(0xFFF2F8FC),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF0284C7), Color(0xFF0EA5E9)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF081926), Color(0xFF0C4A6E), Color(0xFF0369A1)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Full-Stack Software Engineering — Royal Sapphire & Teal Pulse
  static const CareerTrackThemePalette fullStack = CareerTrackThemePalette(
    slug: 'fullstack',
    label: 'Full-Stack',
    icon: Icons.layers_rounded,
    primary: Color(0xFF2563EB),
    primaryDark: Color(0xFF0B1426),
    primaryLight: Color(0xFF3B82F6),
    primarySubtle: Color(0xFFEFF6FF),
    accent: Color(0xFF14B8A6),
    accentLight: Color(0xFFF0FDFA),
    accentSecondary: Color(0xFF0D9488),
    background: Color(0xFFF3F6FC),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF0B1426), Color(0xFF1E3A8A), Color(0xFF1D4ED8)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Cybersecurity — Deep Matrix Teal & Signal Lime
  static const CareerTrackThemePalette cybersecurity = CareerTrackThemePalette(
    slug: 'cybersecurity',
    label: 'Cybersecurity',
    icon: Icons.shield_rounded,
    primary: Color(0xFF0F766E),
    primaryDark: Color(0xFF051A17),
    primaryLight: Color(0xFF14B8A6),
    primarySubtle: Color(0xFFCCFBF1),
    accent: Color(0xFF22C55E),
    accentLight: Color(0xFFF0FDF4),
    accentSecondary: Color(0xFF16A34A),
    background: Color(0xFFF1FAF8),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF051A17), Color(0xFF134E4A), Color(0xFF115E59)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// UI/UX Design — Creative Rose Magenta & Warm Apricot
  static const CareerTrackThemePalette uiUx = CareerTrackThemePalette(
    slug: 'ui_ux',
    label: 'UI/UX Design',
    icon: Icons.palette_rounded,
    primary: Color(0xFFE11D48),
    primaryDark: Color(0xFF1F0A12),
    primaryLight: Color(0xFFF43F5E),
    primarySubtle: Color(0xFFFFE4E6),
    accent: Color(0xFFF97316),
    accentLight: Color(0xFFFFF7ED),
    accentSecondary: Color(0xFFEA580C),
    background: Color(0xFFFFF6F8),
    primaryGradient: LinearGradient(
      colors: [Color(0xFFE11D48), Color(0xFFF43F5E)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF1F0A12), Color(0xFF881337), Color(0xFFBE123C)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Algorithms & Competitive Systems — Graphite Steel & Electric Gold
  static const CareerTrackThemePalette algorithms = CareerTrackThemePalette(
    slug: 'algorithms',
    label: 'Algorithms',
    icon: Icons.emoji_events_rounded,
    primary: Color(0xFF334155),
    primaryDark: Color(0xFF0F172A),
    primaryLight: Color(0xFF475569),
    primarySubtle: Color(0xFFE2E8F0),
    accent: Color(0xFFD97706),
    accentLight: Color(0xFFFEF3C7),
    accentSecondary: Color(0xFFB45309),
    background: Color(0xFFF4F5F7),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF334155), Color(0xFF475569)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Data Science & Analytics — Crisp Cyan & Indigo Spark
  static const CareerTrackThemePalette dataScience = CareerTrackThemePalette(
    slug: 'data_science',
    label: 'Data Science',
    icon: Icons.analytics_rounded,
    primary: Color(0xFF0891B2),
    primaryDark: Color(0xFF082026),
    primaryLight: Color(0xFF06B6D4),
    primarySubtle: Color(0xFFCFFAFE),
    accent: Color(0xFF6366F1),
    accentLight: Color(0xFFEEF2FF),
    accentSecondary: Color(0xFF4F46E5),
    background: Color(0xFFF1FAFC),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF0891B2), Color(0xFF06B6D4)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF082026), Color(0xFF155E75), Color(0xFF0E7490)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Game Development — Vivid Crimson & Hyper Violet
  static const CareerTrackThemePalette gameDev = CareerTrackThemePalette(
    slug: 'game_dev',
    label: 'Game Dev',
    icon: Icons.sports_esports_rounded,
    primary: Color(0xFFDC2626),
    primaryDark: Color(0xFF1D0909),
    primaryLight: Color(0xFFEF4444),
    primarySubtle: Color(0xFFFEE2E2),
    accent: Color(0xFF9333EA),
    accentLight: Color(0xFFFAF5FF),
    accentSecondary: Color(0xFF7E22CE),
    background: Color(0xFFFDF5F5),
    primaryGradient: LinearGradient(
      colors: [Color(0xFFDC2626), Color(0xFFEA580C)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF1D0909), Color(0xFF7F1D1D), Color(0xFF991B1B)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Software Quality Assurance — Emerald Forest & Sky Blue
  static const CareerTrackThemePalette qa = CareerTrackThemePalette(
    slug: 'software_qa',
    label: 'QA Eng',
    icon: Icons.verified_rounded,
    primary: Color(0xFF047857),
    primaryDark: Color(0xFF062018),
    primaryLight: Color(0xFF059669),
    primarySubtle: Color(0xFFD1FAE5),
    accent: Color(0xFF0EA5E9),
    accentLight: Color(0xFFE0F2FE),
    accentSecondary: Color(0xFF0284C7),
    background: Color(0xFFF1FBF7),
    primaryGradient: LinearGradient(
      colors: [Color(0xFF047857), Color(0xFF10B981)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
    heroGradient: LinearGradient(
      colors: [Color(0xFF062018), Color(0xFF065F46), Color(0xFF047857)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ),
  );

  /// Resolves the signature theme palette for any career track title or slug.
  static CareerTrackThemePalette forTrackTitle(String titleOrSlug) {
    final t = titleOrSlug.trim().toLowerCase();
    if (t.contains('ai') ||
        t.contains('machine learning') ||
        t.contains('artificial intelligence') ||
        t.contains('deep learning') ||
        t.contains('nlp')) {
      return aiMl;
    }
    if (t.contains('cyber') || t.contains('security')) {
      return cybersecurity;
    }
    if (t.contains('ui') || t.contains('ux') || t.contains('design')) {
      return uiUx;
    }
    if (t.contains('data science') ||
        t.contains('data eng') ||
        t.contains('analytics')) {
      return dataScience;
    }
    if (t.contains('algorithm') ||
        t.contains('competitive') ||
        t.contains('systems')) {
      return algorithms;
    }
    if (t.contains('backend') ||
        t.contains('cloud') ||
        t.contains('devops')) {
      return backendCloud;
    }
    if (t.contains('full-stack') ||
        t.contains('fullstack') ||
        t.contains('frontend') ||
        t.contains('web')) {
      return fullStack;
    }
    if (t.contains('game')) {
      return gameDev;
    }
    if (t.contains('quality') || t.contains('qa') || t.contains('test')) {
      return qa;
    }
    return mobile;
  }

  /// Dark-mode adaptation preserving this career track's signature primary & accent hues.
  CareerTrackThemePalette toDark() {
    return CareerTrackThemePalette(
      slug: slug,
      label: label,
      icon: icon,
      primary: primaryLight,
      primaryDark: primaryDark,
      primaryLight: primaryLight,
      primarySubtle: primary.withValues(alpha: 0.18),
      accent: accent,
      accentLight: accent.withValues(alpha: 0.16),
      accentSecondary: accent,
      background: const Color(0xFF0B0F19),
      primaryGradient: primaryGradient,
      heroGradient: heroGradient,
    );
  }
}

/// Reactive Riverpod provider returning the active [CareerTrackThemePalette]
/// for the student's currently selected target career track and dark/light mode.
final activeCareerThemeProvider = Provider<CareerTrackThemePalette>((ref) {
  final targetCareer = ref.watch(
    studentProfileProvider.select((s) => s.targetCareer),
  );
  final mode = ref.watch(themeModeProvider);
  final base = CareerTrackThemePalette.forTrackTitle(targetCareer);
  return mode == ThemeMode.dark ? base.toDark() : base;
});
