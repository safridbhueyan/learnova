import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../src/core/animations/app_animations.dart';
import '../../../../src/features/screens/learning_resources/learning_resources_screen.dart';
import '../../../../src/features/screens/personalized_roadmap/personalized_roadmap_screen.dart';

final learnHubTabProvider = NotifierProvider<_LearnHubTabNotifier, int>(
  _LearnHubTabNotifier.new,
);

class _LearnHubTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = index.clamp(0, 1);
}

/// Primary Student "Learn" tab (Section 13) combining the structured Beginner ->
/// Professional Roadmap and the curated YouTube tutorial hub.
class LearnHubScreen extends ConsumerWidget {
  const LearnHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedTab = ref.watch(learnHubTabProvider);

    return Scaffold(
      backgroundColor: AppColor.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 6.h),
              child: Container(
                padding: EdgeInsets.all(4.r),
                decoration: BoxDecoration(
                  color: AppColor.surfaceLight,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            ref.read(learnHubTabProvider.notifier).setTab(0),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: EdgeInsets.symmetric(vertical: 9.h),
                          decoration: BoxDecoration(
                            color: selectedTab == 0
                                ? AppColor.primary
                                : AppColor.transparent,
                            borderRadius: BorderRadius.circular(11.r),
                          ),
                          child: Center(
                            child: Text(
                              'Learning Roadmap',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5.sp.clamp(11.5, 14.5),
                                fontWeight: FontWeight.w700,
                                color: selectedTab == 0
                                    ? AppColor.textOnPrimary
                                    : AppColor.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () =>
                            ref.read(learnHubTabProvider.notifier).setTab(1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: EdgeInsets.symmetric(vertical: 9.h),
                          decoration: BoxDecoration(
                            color: selectedTab == 1
                                ? AppColor.primary
                                : AppColor.transparent,
                            borderRadius: BorderRadius.circular(11.r),
                          ),
                          child: Center(
                            child: Text(
                              'YouTube Tutorials',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5.sp.clamp(11.5, 14.5),
                                fontWeight: FontWeight.w700,
                                color: selectedTab == 1
                                    ? AppColor.textOnPrimary
                                    : AppColor.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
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
}
