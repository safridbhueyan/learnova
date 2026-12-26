import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../result_analyzer/provider/result_analyzer_provider.dart';
import '../skill_gap/provider/skill_gap_provider.dart';
import '../skill_gap/widgets/skill_progress_bar_widget.dart';
import '../student_profile/provider/student_profile_provider.dart';

class CareerTabNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void setTab(int index) => state = index;
}

final careerTabProvider = NotifierProvider<CareerTabNotifier, int>(
  CareerTabNotifier.new,
);

class CareerRecommendationsScreen extends ConsumerWidget {
  const CareerRecommendationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTab = ref.watch(careerTabProvider);
    final analyzerState = ref.watch(resultAnalyzerProvider);
    final topThree = analyzerState.realRecommendations.take(3).toList();
    final gapItems = ref.watch(skillGapProvider);
    final student = ref.watch(studentProfileProvider);
    final activePalette = ref.watch(activeCareerThemeProvider);

    return Scaffold(
      backgroundColor: activePalette.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Dynamic Career Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Career Intelligence',
                          style: TextStyle(
                            fontSize: 22.sp.clamp(19.0, 26.0),
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        2.verticalSpace,
                        Row(
                          children: [
                            Container(
                              width: 8.r,
                              height: 8.r,
                              decoration: BoxDecoration(
                                color: activePalette.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            6.horizontalSpace,
                            Flexible(
                              child: Text(
                                'Active Theme: ${activePalette.label} • ${student.targetCareer}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: activePalette.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  8.horizontalSpace,
                  InkWell(
                    onTap: () => context.push(AppRoutes.careerReadiness),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 280),
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color: activePalette.primaryDark,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bolt_rounded,
                            size: 15.sp,
                            color: activePalette.accent,
                          ),
                          5.horizontalSpace,
                          Text(
                            'Readiness',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w700,
                              color: AppColor.textOnPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              16.verticalSpace,

              // Capsule Switcher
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
                      child: _buildSegmentPill(
                        label: 'Top 3 Career Tracks',
                        isSelected: activeTab == 0,
                        activeColor: activePalette.primary,
                        onTap: () =>
                            ref.read(careerTabProvider.notifier).setTab(0),
                      ),
                    ),
                    Expanded(
                      child: _buildSegmentPill(
                        label: 'Skill Gap Matrix',
                        isSelected: activeTab == 1,
                        activeColor: activePalette.primary,
                        onTap: () =>
                            ref.read(careerTabProvider.notifier).setTab(1),
                      ),
                    ),
                  ],
                ),
              ),
              14.verticalSpace,

              if (activeTab == 0)
                Padding(
                  padding: EdgeInsets.only(bottom: 12.h),
                  child: Text(
                    'Based on ${analyzerState.subjects.length} course grades. Tap any track to switch your career focus and app theme.',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColor.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),

              CustomAnimatedSwitcher(
                key: ValueKey('career_tab_$activeTab'),
                child: activeTab == 0
                    ? Column(
                        children: List.generate(topThree.length, (index) {
                          final rec = topThree[index];
                          final trackPalette =
                              CareerTrackThemePalette.forTrackTitle(
                                rec.careerPathTitle,
                              );
                          final isSelected =
                              activePalette.slug == trackPalette.slug ||
                              student.targetCareer.toLowerCase() ==
                                  rec.careerPathTitle.toLowerCase();

                          return ScaleFadeEntrance(
                            delay: Duration(milliseconds: index * 70),
                            child: _ThemedCareerRecommendationCard(
                              rank: index + 1,
                              title: rec.careerPathTitle,
                              suitabilityScore: rec.suitabilityScore,
                              reasoning: rec.aiReasoningText,
                              primaryStack: rec.primaryTechStack,
                              strongestSubjects: rec.strongestSubjects,
                              trackPalette: trackPalette,
                              isActiveTrack: isSelected,
                              onSelect: () {
                                ref
                                    .read(studentProfileProvider.notifier)
                                    .updateTargetCareer(rec.careerPathTitle);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: trackPalette.primaryDark,
                                    content: Text(
                                      'Switched to ${rec.careerPathTitle} • ${trackPalette.label} theme applied',
                                    ),
                                  ),
                                );
                              },
                            ),
                          );
                        }),
                      )
                    : Column(
                        children: List.generate(gapItems.length, (index) {
                          final item = gapItems[index];
                          return ScaleFadeEntrance(
                            delay: Duration(milliseconds: index * 70),
                            child: SkillProgressBarWidget(gapItem: item),
                          );
                        }),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegmentPill({
    required String label,
    required bool isSelected,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : AppColor.transparent,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Center(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? AppColor.textOnPrimary
                  : AppColor.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemedCareerRecommendationCard extends StatelessWidget {
  final int rank;
  final String title;
  final int suitabilityScore;
  final String reasoning;
  final List<String> primaryStack;
  final List<String> strongestSubjects;
  final CareerTrackThemePalette trackPalette;
  final bool isActiveTrack;
  final VoidCallback onSelect;

  const _ThemedCareerRecommendationCard({
    required this.rank,
    required this.title,
    required this.suitabilityScore,
    required this.reasoning,
    required this.primaryStack,
    required this.strongestSubjects,
    required this.trackPalette,
    required this.isActiveTrack,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: isActiveTrack ? trackPalette.primary : AppColor.cardBorder,
          width: isActiveTrack ? 2.0 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isActiveTrack
                ? trackPalette.primary.withValues(alpha: 0.14)
                : AppColor.shadow,
            blurRadius: isActiveTrack ? 20 : 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Rank + Theme Color Swatch Bar
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  gradient: trackPalette.primaryGradient,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  trackPalette.icon,
                  color: AppColor.textOnPrimary,
                  size: 20.sp,
                ),
              ),
              12.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: trackPalette.primarySubtle,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '#$rank MATCH • ${trackPalette.label.toUpperCase()}',
                            style: TextStyle(
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w800,
                              color: trackPalette.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    4.verticalSpace,
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15.5.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              8.horizontalSpace,
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: trackPalette.accentLight,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '$suitabilityScore%',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w900,
                    color: trackPalette.accentSecondary,
                  ),
                ),
              ),
            ],
          ),
          12.verticalSpace,
          Text(
            reasoning,
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColor.textSecondary,
              height: 1.4,
            ),
          ),
          12.verticalSpace,
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: primaryStack.map((tech) {
              return Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: trackPalette.primarySubtle,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  tech,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w700,
                    color: trackPalette.primary,
                  ),
                ),
              );
            }).toList(),
          ),
          14.verticalSpace,
          // Theme Preview Swatch + Action Button
          Row(
            children: [
              // Swatch dots previewing the track's app theme
              Row(
                children: [
                  _swatchDot(trackPalette.primaryDark),
                  4.horizontalSpace,
                  _swatchDot(trackPalette.primary),
                  4.horizontalSpace,
                  _swatchDot(trackPalette.accent),
                ],
              ),
              12.horizontalSpace,
              Expanded(
                child: isActiveTrack
                    ? Container(
                        padding: EdgeInsets.symmetric(vertical: 11.h),
                        decoration: BoxDecoration(
                          color: trackPalette.accentLight,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 16.sp,
                              color: trackPalette.accentSecondary,
                            ),
                            6.horizontalSpace,
                            Text(
                              'Active Track & Theme',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w800,
                                color: trackPalette.accentSecondary,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: trackPalette.primary,
                          foregroundColor: AppColor.textOnPrimary,
                          padding: EdgeInsets.symmetric(vertical: 11.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        onPressed: onSelect,
                        icon: Icon(Icons.palette_outlined, size: 16.sp),
                        label: const Text('Switch Track & Theme'),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _swatchDot(Color color) {
    return Container(
      width: 14.r,
      height: 14.r,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
    );
  }
}
