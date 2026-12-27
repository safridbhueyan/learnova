import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/animations/app_animations.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/result_analyzer/provider/result_analyzer_provider.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../../learning/application/skill_roadmap_lock_provider.dart';
import '../../../learning/presentation/screens/learn_hub_screen.dart';

/// Dramatic, heavily animated screen shown right after scanning & saving a marksheet.
/// Reveals the student's Top 3 Career Tracks AND Top 3 Skills to Learn on the locked roadmap.
class PostScanSkillRevealScreen extends ConsumerWidget {
  final int savedCourseCount;
  final double semesterGpa;
  final String semesterLabel;

  const PostScanSkillRevealScreen({
    super.key,
    required this.savedCourseCount,
    required this.semesterGpa,
    required this.semesterLabel,
  });

  void _exitToRoute(BuildContext context, String route) {
    final router = GoRouter.of(context);
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.popUntil((r) => r.isFirst);
    }
    router.go(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(activeCareerThemeProvider);
    final topThreeTracks = ref
        .watch(resultAnalyzerProvider)
        .realRecommendations
        .take(3)
        .toList();
    final roadmapState = ref.watch(skillRoadmapLockProvider);
    final topThreeSkills = roadmapState.topThreeSkillsToLearn;

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 30.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      LearnovaBadgePill(
                        label: 'SCAN ANALYSIS COMPLETE',
                        foregroundColor: AppColor.mastered,
                        backgroundColor: AppColor.masteredLight,
                        icon: Icons.verified_rounded,
                      ),
                      IconButton(
                        onPressed: () => _exitToRoute(context, AppRoutes.home),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  14.verticalSpace,

                  // Animated Hero Result Card
                  ScaleFadeEntrance(
                    duration: const Duration(milliseconds: 620),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: double.infinity,
                      padding: EdgeInsets.all(20.r),
                      decoration: BoxDecoration(
                        gradient: palette.heroGradient,
                        borderRadius: BorderRadius.circular(24.r),
                        boxShadow: [
                          BoxShadow(
                            color: palette.primary.withValues(alpha: 0.25),
                            blurRadius: 24,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          PulseGlowWrapper(
                            glowColor: palette.accent,
                            borderRadius: 999,
                            child: Container(
                              padding: EdgeInsets.all(14.r),
                              decoration: BoxDecoration(
                                color: palette.accent,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColor.textOnPrimary,
                                size: 30.sp,
                              ),
                            ),
                          ),
                          14.verticalSpace,
                          Text(
                            '$savedCourseCount Courses Verified!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 21.sp,
                              fontWeight: FontWeight.w900,
                              color: AppColor.textOnPrimary,
                              letterSpacing: -0.4,
                            ),
                          ),
                          4.verticalSpace,
                          Text(
                            '$semesterLabel • SGPA ${semesterGpa.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w700,
                              color: palette.accent,
                            ),
                          ),
                          8.verticalSpace,
                          Text(
                            'We analyzed your transcript to unlock your Top 3 Career Tracks and build your locked Skill Learning Roadmap.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: Colors.white.withValues(alpha: 0.80),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  22.verticalSpace,

                  // Section 1: Top 3 Skills You Need to Learn
                  SlideFadeEntrance(
                    delay: const Duration(milliseconds: 160),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Top 3 Skills to Learn',
                          style: TextStyle(
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        4.verticalSpace,
                        Text(
                          'Complete each skill tutorial in order to unlock the next node on your roadmap.',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  12.verticalSpace,

                  ...List.generate(topThreeSkills.length, (idx) {
                    final skill = topThreeSkills[idx];
                    final isUnlocked = idx == 0 || roadmapState.isNodeUnlocked(
                      roadmapState.nodes.indexWhere((n) => n.id == skill.id),
                    );
                    return SlideFadeEntrance(
                      delay: Duration(milliseconds: 240 + (idx * 130)),
                      offset: Offset(idx.isEven ? -28 : 28, 20),
                      child: Container(
                        margin: EdgeInsets.only(bottom: 12.h),
                        padding: EdgeInsets.all(16.r),
                        decoration: BoxDecoration(
                          color: AppColor.surface,
                          borderRadius: BorderRadius.circular(20.r),
                          border: Border.all(
                            color: isUnlocked
                                ? palette.primary
                                : AppColor.cardBorder,
                            width: isUnlocked ? 1.8 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 44.r,
                              height: 44.r,
                              decoration: BoxDecoration(
                                gradient: isUnlocked
                                    ? palette.primaryGradient
                                    : null,
                                color: isUnlocked
                                    ? null
                                    : AppColor.surfaceLight,
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                              child: Center(
                                child: isUnlocked
                                    ? Text(
                                        '#${idx + 1}',
                                        style: TextStyle(
                                          fontSize: 15.sp,
                                          fontWeight: FontWeight.w900,
                                          color: AppColor.textOnPrimary,
                                        ),
                                      )
                                    : Icon(
                                        Icons.lock_rounded,
                                        size: 19.sp,
                                        color: AppColor.textMuted,
                                      ),
                              ),
                            ),
                            12.horizontalSpace,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      LearnovaBadgePill(
                                        label: isUnlocked
                                            ? 'UNLOCKED • START HERE'
                                            : 'LOCKED • STEP ${idx + 1}',
                                        foregroundColor: isUnlocked
                                            ? palette.primary
                                            : AppColor.textMuted,
                                        backgroundColor: isUnlocked
                                            ? palette.primarySubtle
                                            : AppColor.surfaceLight,
                                      ),
                                    ],
                                  ),
                                  6.verticalSpace,
                                  Text(
                                    skill.skillName,
                                    style: TextStyle(
                                      fontSize: 14.5.sp,
                                      fontWeight: FontWeight.w800,
                                      color: AppColor.textPrimary,
                                    ),
                                  ),
                                  2.verticalSpace,
                                  Text(
                                    'Tutorial: ${skill.tutorialTitle} (${skill.tutorialDuration})',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: AppColor.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  18.verticalSpace,

                  // Section 2: Top 3 Recommended Career Tracks (tap switches theme!)
                  SlideFadeEntrance(
                    delay: const Duration(milliseconds: 520),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Top 3 Matching Career Tracks',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                          ),
                        ),
                        4.verticalSpace,
                        Text(
                          'Tap any track to switch your career roadmap & app theme.',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColor.textSecondary,
                          ),
                        ),
                        10.verticalSpace,
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          clipBehavior: Clip.none,
                          child: Row(
                            children: topThreeTracks.map((track) {
                              final tp = CareerTrackThemePalette.forTrackTitle(
                                track.careerPathTitle,
                              );
                              final active = tp.slug == palette.slug;
                              return Padding(
                                padding: EdgeInsets.only(right: 10.w),
                                child: GestureDetector(
                                  onTap: () {
                                    ref
                                        .read(studentProfileProvider.notifier)
                                        .updateTargetCareer(
                                          track.careerPathTitle,
                                        );
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 240),
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 14.w,
                                      vertical: 10.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: active
                                          ? tp.primary
                                          : AppColor.surface,
                                      borderRadius: BorderRadius.circular(14.r),
                                      border: Border.all(
                                        color: active
                                            ? tp.primary
                                            : AppColor.cardBorder,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          tp.icon,
                                          size: 16.sp,
                                          color: active
                                              ? AppColor.textOnPrimary
                                              : tp.primary,
                                        ),
                                        8.horizontalSpace,
                                        Text(
                                          '${tp.label} • ${track.suitabilityScore}%',
                                          style: TextStyle(
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w800,
                                            color: active
                                                ? AppColor.textOnPrimary
                                                : AppColor.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),

                  24.verticalSpace,

                  // Pulsing Primary CTA straight to the Locked Roadmap Map
                  PulseGlowWrapper(
                    glowColor: palette.primary,
                    borderRadius: 16,
                    child: LearnovaPrimaryButton(
                      id: 'post_scan_open_roadmap_btn',
                      label: 'Start Locked Skill Roadmap',
                      backgroundColor: palette.primary,
                      trailingIcon: Icons.route_rounded,
                      onPressed: () {
                        ref.read(learnHubTabProvider.notifier).setTab(0);
                        _exitToRoute(context, AppRoutes.learn);
                      },
                    ),
                  ),
                  10.verticalSpace,
                  LearnovaOutlinedButton(
                    id: 'post_scan_go_home_btn',
                    label: 'Return to Dashboard',
                    onPressed: () => _exitToRoute(context, AppRoutes.home),
                  ),
                ],
              ),
            ),
          ),

          // Celebratory particle burst on arrival (non-interactive)
          IgnorePointer(
            child: CelebrationBurstOverlay(
              triggerId: 1,
              colors: [palette.primary, palette.accent, AppColor.info],
            ),
          ),
        ],
      ),
    );
  }
}
