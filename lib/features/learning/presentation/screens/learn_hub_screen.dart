import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../src/features/screens/personalized_roadmap/personalized_roadmap_screen.dart';
import '../../../coding_lab/presentation/screens/mobile_code_lab_screen.dart';
import '../../application/skill_roadmap_lock_provider.dart';

final learnHubTabProvider = NotifierProvider<_LearnHubTabNotifier, int>(
  _LearnHubTabNotifier.new,
);

class _LearnHubTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void setTab(int index) => state = 0;
}

/// Focused Learn & Upskill Studio showing exclusively the locked sequential
/// roadmap and in-app YouTube tutorials for the student's selected career stack.
class LearnHubScreen extends ConsumerWidget {
  const LearnHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 10.h),
              child: Row(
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
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const MobileCodeLabScreen(),
                        ),
                      );
                    },
                    child: Container(
                      margin: EdgeInsets.only(right: 8.w),
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: palette.primarySubtle,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: palette.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.terminal_rounded,
                            size: 13.r,
                            color: palette.primary,
                          ),
                          4.horizontalSpace,
                          Text(
                            'Code Lab',
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w800,
                              color: palette.primary,
                            ),
                          ),
                        ],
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
                      '$completed/${roadmap.nodes.length} Completed',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.accentSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(
              child: PersonalizedRoadmapScreen(
                key: ValueKey('learn_roadmap'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
