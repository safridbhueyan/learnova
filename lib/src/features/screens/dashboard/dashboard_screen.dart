import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../features/authentication/application/auth_controller.dart';
import '../../../../features/authentication/domain/entities/auth_session_state.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../result_analyzer/provider/result_analyzer_provider.dart';
import '../student_profile/provider/student_profile_provider.dart';
import 'provider/dashboard_provider.dart';
import 'widgets/ai_insight_banner.dart';
import 'widgets/career_goal_card.dart';
import 'widgets/quick_stats_grid.dart';
import 'widgets/readiness_gauge_widget.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardProvider);
    final student = ref.watch(studentProfileProvider);
    final analyzerState = ref.watch(resultAnalyzerProvider);
    final authSession = ref.watch(authControllerProvider).valueOrNull;
    final showSchemaNotice =
        authSession is AuthAuthenticated && authSession.schemaMigrationPending;

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: Row(
          children: [
            GestureDetector(
              onTap: () => context.go(AppRoutes.profile),
              child: CircleAvatar(
                radius: 18.r,
                backgroundColor: AppColor.primary,
                child: Text(
                  student.name.isNotEmpty ? student.name[0].toUpperCase() : 'S',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColor.textOnPrimary,
                  ),
                ),
              ),
            ),
            10.horizontalSpace,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    student.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  Text(
                    '${student.university} • ${student.department}',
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
        actions: [
          IconButton(
            icon: Icon(
              Icons.psychology_rounded,
              color: AppColor.primary,
              size: 22.r,
            ),
            tooltip: 'AI Career Advisor',
            onPressed: () => context.push(AppRoutes.aiAdvisor),
          ),
          IconButton(
            icon: Icon(
              Icons.notifications_none_rounded,
              color: AppColor.primary,
              size: 22.r,
            ),
            tooltip: 'Notifications',
            onPressed: () => context.push(AppRoutes.notifications),
          ),
          IconButton(
            icon: Icon(
              Icons.logout_rounded,
              color: AppColor.missing,
              size: 20.r,
            ),
            tooltip: 'Sign Out',
            onPressed: () {
              ref.read(authControllerProvider.notifier).signOut();
            },
          ),
          4.horizontalSpace,
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showSchemaNotice) ...[
              Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: AppColor.infoLight,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: AppColor.info.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.storage_rounded,
                      color: AppColor.info,
                      size: 18.sp,
                    ),
                    10.horizontalSpace,
                    Expanded(
                      child: Text(
                        'Supabase Auth is active! Run supabase/migrations/00001_initial_learnova_schema.sql and supabase/seed.sql in your Supabase SQL Editor to enable full cloud table persistence.',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColor.textPrimary,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              14.verticalSpace,
            ],
            ScaleFadeEntrance(
              delay: Duration.zero,
              child: CareerGoalCard(
                careerGoal: summary.careerGoal,
                matchPercentage: summary.careerMatchPercentage,
                skillMasteryPercentage: summary.skillProgressPercentage,
              ),
            ),
            14.verticalSpace,
            ScaleFadeEntrance(
              delay: const Duration(milliseconds: 60),
              child: InkWell(
                onTap: () => context.push(AppRoutes.marksheets),
                borderRadius: BorderRadius.circular(16.r),
                child: Container(
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: AppColor.cardBg,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(
                      color: analyzerState.hasUploadedResults
                          ? AppColor.mastered.withValues(alpha: 0.4)
                          : AppColor.accent.withValues(alpha: 0.4),
                      width: 1.w,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: AppColor.shadow,
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(10.r),
                        decoration: BoxDecoration(
                          color: analyzerState.hasUploadedResults
                              ? AppColor.masteredLight
                              : AppColor.accentLight,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          analyzerState.hasUploadedResults
                              ? Icons.verified_outlined
                              : Icons.upload_file_rounded,
                          color: analyzerState.hasUploadedResults
                              ? AppColor.mastered
                              : AppColor.accent,
                          size: 20.sp,
                        ),
                      ),
                      12.horizontalSpace,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Semester Marksheets & SGPA',
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColor.textPrimary,
                              ),
                            ),
                            2.verticalSpace,
                            Text(
                              analyzerState.hasUploadedResults
                                  ? '${analyzerState.subjects.length} Course Marks • Tap to view 1st–8th Semester Marksheets'
                                  : 'Upload Marksheets via Camera/Gallery to view Semester SGPA',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: AppColor.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14.sp,
                        color: AppColor.primary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            14.verticalSpace,
            ScaleFadeEntrance(
              delay: const Duration(milliseconds: 120),
              child: GestureDetector(
                onTap: () => context.push(AppRoutes.careerReadiness),
                child: ReadinessGaugeWidget(
                  readinessScore: summary.jobReadinessScore,
                  statusLabel: 'Tap for AI Readiness & Mock Interview',
                ),
              ),
            ),
            14.verticalSpace,
            ScaleFadeEntrance(
              delay: const Duration(milliseconds: 180),
              child: const AIInsightBanner(
                text:
                    'Dart & Flutter UI at 88%+. Completing REST API integration and Clean Architecture qualifies you for top roles.',
              ),
            ),
            18.verticalSpace,
            ScaleFadeEntrance(
              delay: const Duration(milliseconds: 240),
              child: Text(
                'Quick Access Hub',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                  color: AppColor.textPrimary,
                ),
              ),
            ),
            10.verticalSpace,
            ScaleFadeEntrance(
              delay: const Duration(milliseconds: 300),
              child: QuickStatsGrid(
                skillProgress: summary.skillProgressPercentage,
                completedRoadmap: summary.completedRoadmapItems,
                totalRoadmap: summary.totalRoadmapItems,
                skillGaps: summary.skillGapsCount,
                jobMatches: summary.recommendedJobsCount,
              ),
            ),
            24.verticalSpace,
          ],
        ),
      ),
    );
  }
}
