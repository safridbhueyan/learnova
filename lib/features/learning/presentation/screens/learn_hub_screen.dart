import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../src/core/animations/app_animations.dart';
import '../../../../src/features/screens/learning_resources/learning_resources_screen.dart';
import '../../../../src/features/screens/personalized_roadmap/personalized_roadmap_screen.dart';
import '../../application/skill_roadmap_lock_provider.dart';

final learnHubTabProvider = NotifierProvider<_LearnHubTabNotifier, int>(
  _LearnHubTabNotifier.new,
);

class _LearnHubTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = index.clamp(0, 1);
}

/// Unified single-header Learn & Upskill Studio (eliminates double nested AppBars).
class LearnHubScreen extends ConsumerWidget {
  const LearnHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(learnHubTabProvider);
    final roadmap = ref.watch(skillRoadmapLockProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final completed = roadmap.completedCount;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 12.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Learn & Upskill',
                          style: TextStyle(
                            fontSize: 22.sp.clamp(19.0, 26.0),
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 5.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.accentLight,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$completed/${roadmap.nodes.length} Unlocked',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.accentSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  14.verticalSpace,
                  Container(
                    padding: EdgeInsets.all(4.r),
                    decoration: BoxDecoration(
                      color: AppColor.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: AppColor.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildTabOption(
                            label: 'Roadmap Modules',
                            selected: selectedTab == 0,
                            activeColor: palette.primary,
                            onTap: () => ref
                                .read(learnHubTabProvider.notifier)
                                .setTab(0),
                          ),
                        ),
                        Expanded(
                          child: _buildTabOption(
                            label: 'YouTube Playlists',
                            selected: selectedTab == 1,
                            activeColor: palette.primary,
                            onTap: () => ref
                                .read(learnHubTabProvider.notifier)
                                .setTab(1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: CustomAnimatedSwitcher(
                child: selectedTab == 0
                    ? const PersonalizedRoadmapScreen(
                        key: ValueKey('learn_roadmap'),
                      )
                    : const LearningResourcesScreen(
                        key: ValueKey('learn_youtube'),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabOption({
    required String label,
    required bool selected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppColor.transparent,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Center(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: selected ? AppColor.textOnPrimary : AppColor.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
