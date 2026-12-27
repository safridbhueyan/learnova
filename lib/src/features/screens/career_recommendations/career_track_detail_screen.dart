import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../student_profile/provider/student_profile_provider.dart';

class CareerTrackDetailScreen extends ConsumerWidget {
  final int rank;
  final String title;
  final int suitabilityScore;
  final String reasoning;
  final List<String> primaryStack;
  final List<String> strongestSubjects;
  final CareerTrackThemePalette trackPalette;

  const CareerTrackDetailScreen({
    super.key,
    required this.rank,
    required this.title,
    required this.suitabilityScore,
    required this.reasoning,
    required this.primaryStack,
    required this.strongestSubjects,
    required this.trackPalette,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePalette = ref.watch(activeCareerThemeProvider);
    final student = ref.watch(studentProfileProvider);
    final isActiveTrack =
        activePalette.slug == trackPalette.slug ||
        student.targetCareer.toLowerCase() == title.toLowerCase();

    return Scaffold(
      backgroundColor: activePalette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text('Track #$rank Details'),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 32.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Banner
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20.r),
              decoration: BoxDecoration(
                gradient: trackPalette.heroGradient,
                borderRadius: BorderRadius.circular(22.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10.r),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        child: Icon(
                          trackPalette.icon,
                          color: Colors.white,
                          size: 24.r,
                        ),
                      ),
                      const Spacer(),
                      LearnovaBadgePill(
                        label: '$suitabilityScore% MATCH',
                        foregroundColor: Colors.white,
                        backgroundColor: trackPalette.accent,
                      ),
                    ],
                  ),
                  14.verticalSpace,
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 21.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  4.verticalSpace,
                  Text(
                    'Rank #$rank Recommendation • ${trackPalette.label} App Theme',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ),
            ),
            18.verticalSpace,

            // AI Reasoning
            _sectionCard(
              title: 'Why This Track Matches You',
              child: Text(
                reasoning,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColor.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
            14.verticalSpace,

            // Primary Tech Stack
            if (primaryStack.isNotEmpty) ...[
              _sectionCard(
                title: 'Core Technology Stack',
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: primaryStack
                      .map(
                        (s) => Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: trackPalette.primarySubtle,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Text(
                            s,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: trackPalette.primary,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              14.verticalSpace,
            ],

            // Strongest Academic Subjects
            if (strongestSubjects.isNotEmpty) ...[
              _sectionCard(
                title: 'Strongest Supporting Courses',
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: strongestSubjects
                      .map(
                        (subj) => Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11.w,
                            vertical: 6.h,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.masteredLight,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Text(
                            subj,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColor.mastered,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              20.verticalSpace,
            ],

            // Actions
            LearnovaPrimaryButton(
              id: 'activate_career_track_${trackPalette.slug}',
              label: isActiveTrack
                  ? 'Active Track & Theme Applied ✓'
                  : 'Select Track & Apply ${trackPalette.label} Theme',
              backgroundColor: isActiveTrack
                  ? AppColor.mastered
                  : trackPalette.primary,
              leadingIcon: isActiveTrack
                  ? Icons.check_circle_rounded
                  : Icons.palette_rounded,
              onPressed: isActiveTrack
                  ? null
                  : () {
                      ref
                          .read(studentProfileProvider.notifier)
                          .updateTargetCareer(title);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: trackPalette.primaryDark,
                          content: Text(
                            'Switched to $title • ${trackPalette.label} theme applied',
                          ),
                        ),
                      );
                    },
            ),
            10.verticalSpace,
            LearnovaOutlinedButton(
              id: 'open_track_roadmap_${trackPalette.slug}',
              label: 'Open Stack Roadmap & Tutorials',
              leadingIcon: Icons.route_rounded,
              onPressed: () {
                if (!isActiveTrack) {
                  ref
                      .read(studentProfileProvider.notifier)
                      .updateTargetCareer(title);
                }
                final router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.go(AppRoutes.learn);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textPrimary,
            ),
          ),
          10.verticalSpace,
          child,
        ],
      ),
    );
  }
}
