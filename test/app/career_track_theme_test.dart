import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:learnova/app/theme/career_track_theme.dart';
import 'package:learnova/src/core/theme/app_theme.dart';
import 'package:learnova/src/features/screens/student_profile/provider/student_profile_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Dynamic CareerTrackThemePalette switching', () {
    test('maps distinct career tracks to unique primary and accent colors', () {
      final mobile = CareerTrackThemePalette.forTrackTitle(
        'Mobile Application Development',
      );
      final ai = CareerTrackThemePalette.forTrackTitle(
        'AI & Machine Learning Engineering',
      );
      final cyber = CareerTrackThemePalette.forTrackTitle(
        'Cybersecurity Engineering',
      );
      final uiUx = CareerTrackThemePalette.forTrackTitle('UI/UX Design');

      expect(mobile.primary, isNot(equals(ai.primary)));
      expect(ai.primary, isNot(equals(cyber.primary)));
      expect(cyber.primary, isNot(equals(uiUx.primary)));
      expect(mobile.slug, 'mobile_app_development');
      expect(ai.slug, 'ai_ml');
      expect(cyber.slug, 'cybersecurity');
      expect(uiUx.slug, 'ui_ux');
    });

    test('activeCareerThemeProvider updates reactively when switching target career', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Default is Flutter Developer -> Mobile palette
      expect(container.read(activeCareerThemeProvider).slug, 'mobile_app_development');

      // Switch to AI & Machine Learning -> Neural Violet palette
      container
          .read(studentProfileProvider.notifier)
          .updateTargetCareer('AI & Machine Learning Engineering');
      final aiTheme = container.read(activeCareerThemeProvider);
      expect(aiTheme.slug, 'ai_ml');
      expect(
        AppTheme.fromPalette(aiTheme).colorScheme.primary,
        equals(aiTheme.primary),
      );

      // Switch to Cybersecurity -> Matrix Teal palette
      container
          .read(studentProfileProvider.notifier)
          .updateTargetCareer('Cybersecurity Engineering');
      final cyberTheme = container.read(activeCareerThemeProvider);
      expect(cyberTheme.slug, 'cybersecurity');
      expect(
        AppTheme.fromPalette(cyberTheme).colorScheme.secondary,
        equals(cyberTheme.accent),
      );
    });
  });
}
