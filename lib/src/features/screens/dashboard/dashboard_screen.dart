import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../app/theme/theme_mode_provider.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../features/academic_ocr/presentation/utils/academic_scan_actions.dart';
import '../../../../features/assessments/presentation/screens/skill_quiz_studio_screen.dart';
import '../../../../features/coding_lab/presentation/screens/mobile_code_lab_screen.dart';
import '../../../../features/profile/presentation/screens/verified_resume_screen.dart';
import '../../../../features/routine_manager/presentation/screens/class_routine_screen.dart';
import '../../../../features/student_hub/presentation/screens/student_hub_screen.dart';
import '../../../../features/study_help/application/pomodoro_focus_provider.dart';
import '../../../../features/study_help/presentation/screens/pomodoro_focus_screen.dart';
import '../../../../features/study_help/presentation/screens/snap_slide_tutor_screen.dart';
import '../../../../features/study_help/presentation/screens/study_help_screen.dart';
import '../../../../features/authentication/application/auth_controller.dart';
import '../../../../features/authentication/domain/entities/auth_session_state.dart';
import '../../../../features/learning/presentation/screens/learn_hub_screen.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../career_recommendations/career_recommendations_screen.dart';
import '../marksheet/provider/marksheet_provider.dart';
import '../result_analyzer/provider/result_analyzer_provider.dart';
import '../student_profile/provider/student_profile_provider.dart';
import 'provider/dashboard_provider.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(dashboardProvider);
    final student = ref.watch(studentProfileProvider);
    final marksheet = ref.watch(marksheetProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final topThree = ref.watch(resultAnalyzerProvider).realRecommendations.take(3).toList();
    final authSession = ref.watch(authControllerProvider).valueOrNull;
    final showSchemaNotice =
        authSession is AuthAuthenticated && authSession.schemaMigrationPending;

    final firstName = student.name.trim().isNotEmpty
        ? student.name.trim().split(' ').first
        : 'Student';
    final liveCgpa = marksheet.cumulativeCGPA > 0
        ? marksheet.cumulativeCGPA.toStringAsFixed(2)
        : student.cgpa;

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Sleek Minimalist Top Command Bar
              _buildCommandBar(
                context,
                ref,
                palette,
                student.name,
                firstName,
                student.department,
                student.avatarUrl,
              ),
              18.verticalSpace,

              if (showSchemaNotice) ...[
                _buildSchemaNoticeBanner(),
                14.verticalSpace,
              ],

              // 2. Dynamic Career-Themed Hero Card with 1-Tap Top 3 Theme Switcher
              ScaleFadeEntrance(
                child: _buildObsidianHeroCard(
                  context: context,
                  ref: ref,
                  palette: palette,
                  careerGoal: summary.careerGoal,
                  matchPct: summary.careerMatchPercentage,
                  masteryPct: summary.skillProgressPercentage,
                  semesterLabel: marksheet.selectedSemester,
                  topThreeTitles: topThree.map((r) => r.careerPathTitle).toList(),
                ),
              ),
              14.verticalSpace,

              // 3. Asymmetric 2-Column Bento Metrics Strip (CGPA + Readiness)
              ScaleFadeEntrance(
                delay: const Duration(milliseconds: 70),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildMetricBentoTile(
                        title: 'Cumulative CGPA',
                        metric: liveCgpa,
                        badgeText: '${marksheet.totalCompletedCredits} Cr',
                        badgeBg: AppColor.accentLight,
                        badgeFg: AppColor.accentSecondary,
                        subtitle: 'Tap for Semester Ledger',
                        icon: Icons.school_rounded,
                        iconColor: AppColor.primary,
                        onTap: () => context.push(AppRoutes.marksheets),
                      ),
                    ),
                    12.horizontalSpace,
                    Expanded(
                      child: _buildMetricBentoTile(
                        title: 'Career Readiness',
                        metric: '${summary.jobReadinessScore}%',
                        badgeText: summary.jobReadinessScore >= 75
                            ? 'Strong'
                            : 'Growing',
                        badgeBg: AppColor.primarySubtle,
                        badgeFg: AppColor.primary,
                        subtitle: 'Mock Interview & Eval',
                        icon: Icons.bolt_rounded,
                        iconColor: AppColor.accent,
                        onTap: () => context.push(AppRoutes.careerReadiness),
                      ),
                    ),
                  ],
                ),
              ),
              16.verticalSpace,

              // 4. Instant Academic OCR Transcript Capture Strip
              ScaleFadeEntrance(
                delay: const Duration(milliseconds: 120),
                child: _buildInstantOcrStudioStrip(context, ref),
              ),
              16.verticalSpace,

              // 4b. Live 7-Day Study Analytics & Pomodoro Focus Card
              ScaleFadeEntrance(
                delay: const Duration(milliseconds: 150),
                child: _buildWeeklyStudyAnalyticsCard(context, ref, palette),
              ),
              20.verticalSpace,

              // 5. Workspace Bento Grid
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Career Workspace',
                    style: TextStyle(
                      fontSize: 16.sp.clamp(15.0, 19.0),
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => context.push(AppRoutes.aiAdvisor),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 14.sp,
                          color: AppColor.primary,
                        ),
                        4.horizontalSpace,
                        Text(
                          'Ask AI Advisor',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColor.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              12.verticalSpace,
              ScaleFadeEntrance(
                delay: const Duration(milliseconds: 160),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12.w,
                  mainAxisSpacing: 12.h,
                  childAspectRatio: 1.48,
                  children: [
                    _buildWorkspaceCard(
                      id: 'ws_skill_matrix',
                      icon: Icons.analytics_outlined,
                      accentColor: AppColor.primary,
                      accentBg: AppColor.primarySubtle,
                      title: '${summary.skillGapsCount} Skill Gaps',
                      subtitle: 'Skill Gap Matrix',
                      onTap: () {
                        ref.read(careerTabProvider.notifier).setTab(1);
                        context.go(AppRoutes.career);
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_roadmap',
                      icon: Icons.route_outlined,
                      accentColor: AppColor.accentSecondary,
                      accentBg: AppColor.accentLight,
                      title:
                          '${summary.completedRoadmapItems}/${summary.totalRoadmapItems} Modules',
                      subtitle: 'Stack Roadmap',
                      onTap: () {
                        ref.read(learnHubTabProvider.notifier).setTab(0);
                        context.go(AppRoutes.learn);
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_class_routine',
                      icon: Icons.calendar_month_rounded,
                      accentColor: AppColor.warning,
                      accentBg: AppColor.warningLight,
                      title: 'Class Routine',
                      subtitle: 'OCR Timetable & Exams',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ClassRoutineScreen(),
                          ),
                        );
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_snap_slide',
                      icon: Icons.document_scanner_outlined,
                      accentColor: AppColor.adminAccent,
                      accentBg: AppColor.adminSubtle,
                      title: 'Snap-a-Slide AI',
                      subtitle: 'Vision & Flashcards',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SnapSlideTutorScreen(),
                          ),
                        );
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_verified_resume',
                      icon: Icons.qr_code_2_rounded,
                      accentColor: AppColor.recruiterAccent,
                      accentBg: AppColor.recruiterSubtle,
                      title: 'Verified Resume',
                      subtitle: '1-Tap PDF & QR',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const VerifiedResumeScreen(),
                          ),
                        );
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_student_hub',
                      icon: Icons.storefront_rounded,
                      accentColor: AppColor.mastered,
                      accentBg: AppColor.masteredLight,
                      title: 'Student Hub',
                      subtitle: 'Gigs, Bids & Wallet',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StudentHubScreen(),
                          ),
                        );
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_study_help',
                      icon: Icons.menu_book_rounded,
                      accentColor: AppColor.missing,
                      accentBg: AppColor.missingLight,
                      title: 'Study Help',
                      subtitle: 'Retakes, Outlines & Notes',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StudyHelpScreen(),
                          ),
                        );
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_code_lab',
                      icon: Icons.terminal_rounded,
                      accentColor: AppColor.primary,
                      accentBg: AppColor.primarySubtle,
                      title: 'Code Compiler',
                      subtitle: 'Basic to Advanced',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const MobileCodeLabScreen(),
                          ),
                        );
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_quiz_studio',
                      icon: Icons.psychology_alt_rounded,
                      accentColor: AppColor.info,
                      accentBg: AppColor.infoLight,
                      title: 'Quiz & Mock AI',
                      subtitle: 'Skill Assessment',
                      onTap: () {
                        Navigator.of(context, rootNavigator: true).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SkillQuizStudioScreen(),
                          ),
                        );
                      },
                    ),
                    _buildWorkspaceCard(
                      id: 'ws_jobs',
                      icon: Icons.work_outline_rounded,
                      accentColor: AppColor.needsImprovement,
                      accentBg: AppColor.warningLight,
                      title: '${summary.recommendedJobsCount} Matched Roles',
                      subtitle: 'Job Marketplace',
                      onTap: () => context.go(AppRoutes.jobs),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCommandBar(
    BuildContext context,
    WidgetRef ref,
    CareerTrackThemePalette palette,
    String fullName,
    String firstName,
    String department,
    String? avatarUrl,
  ) {
    final initial = fullName.isNotEmpty ? fullName[0].toUpperCase() : 'L';
    Widget avatarChild;
    if (avatarUrl != null && avatarUrl.startsWith('http')) {
      avatarChild = ClipRRect(
        borderRadius: BorderRadius.circular(14.r),
        child: CachedNetworkImage(
          imageUrl: avatarUrl,
          fit: BoxFit.cover,
          errorWidget: (_, _, _) => Center(
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textOnPrimary,
              ),
            ),
          ),
        ),
      );
    } else if (avatarUrl != null && File(avatarUrl).existsSync()) {
      avatarChild = ClipRRect(
        borderRadius: BorderRadius.circular(14.r),
        child: Image.file(File(avatarUrl), fit: BoxFit.cover),
      );
    } else {
      avatarChild = Center(
        child: Text(
          initial,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
            color: AppColor.textOnPrimary,
          ),
        ),
      );
    }

    return Row(
      children: [
        GestureDetector(
          onTap: () => context.go(AppRoutes.profile),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            width: 44.r,
            height: 44.r,
            decoration: BoxDecoration(
              gradient: palette.heroGradient,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: avatarChild,
          ),
        ),
        12.horizontalSpace,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, $firstName',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18.sp.clamp(16.0, 22.0),
                  fontWeight: FontWeight.w800,
                  color: Theme.of(context).colorScheme.onSurface,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                department,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w500,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF94A3B8)
                      : AppColor.textSecondary,
                ),
              ),
            ],
          ),
        ),
        _buildTopIconPill(
          icon: Theme.of(context).brightness == Brightness.dark
              ? Icons.light_mode_rounded
              : Icons.dark_mode_rounded,
          tooltip: Theme.of(context).brightness == Brightness.dark
              ? 'Switch to Light Mode'
              : 'Switch to Dark Mode',
          onTap: () => ref
              .read(themeModeProvider.notifier)
              .toggleLightDark(Theme.of(context).brightness),
        ),
        8.horizontalSpace,
        _buildTopIconPill(
          icon: Icons.chat_bubble_outline_rounded,
          tooltip: 'AI Career Advisor',
          onTap: () => context.push(AppRoutes.aiAdvisor),
        ),
        8.horizontalSpace,
        _buildTopIconPill(
          icon: Icons.notifications_none_rounded,
          tooltip: 'Notifications',
          onTap: () => context.push(AppRoutes.notifications),
        ),
      ],
    );
  }

  Widget _buildTopIconPill({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          width: 38.r,
          height: 38.r,
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColor.cardBorder),
          ),
          child: Icon(icon, size: 18.sp, color: iconColor ?? AppColor.textPrimary),
        ),
      ),
    );
  }

  Widget _buildWeeklyStudyAnalyticsCard(
    BuildContext context,
    WidgetRef ref,
    CareerTrackThemePalette palette,
  ) {
    final focus = ref.watch(pomodoroFocusProvider);
    final maxMin = focus.weeklyMinutes
        .fold<int>(60, (m, v) => v > m ? v : m)
        .toDouble();
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final todayIdx = (DateTime.now().weekday - 1).clamp(0, 6);

    return GestureDetector(
      onTap: () {
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => const PomodoroFocusScreen(),
          ),
        );
      },
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: AppColor.cardBorder),
          boxShadow: [
            BoxShadow(
              color: AppColor.shadow,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: palette.primarySubtle,
                    borderRadius: BorderRadius.circular(11.r),
                  ),
                  child: Icon(
                    Icons.timer_rounded,
                    color: palette.primary,
                    size: 18.r,
                  ),
                ),
                10.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Weekly Study & Focus',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      Text(
                        '${focus.totalWeeklyHours.toStringAsFixed(1)} hrs this week • ${focus.dailyStreakDays}d streak',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    focus.isRunning ? focus.formattedClock : 'Focus 25m',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            14.verticalSpace,
            SizedBox(
              height: 64.h,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(7, (i) {
                  final ratio = (focus.weeklyMinutes[i] / maxMin).clamp(
                    0.12,
                    1.0,
                  );
                  final isToday = i == todayIdx;
                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: ratio,
                              child: Container(
                                width: 16.w,
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? palette.accent
                                      : palette.primary.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                              ),
                            ),
                          ),
                        ),
                        5.verticalSpace,
                        Text(
                          days[i],
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: isToday
                                ? FontWeight.w900
                                : FontWeight.w600,
                            color: isToday
                                ? palette.primary
                                : AppColor.textMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSchemaNoticeBanner() {
    return Container(
      padding: EdgeInsets.all(12.r),
      decoration: BoxDecoration(
        color: AppColor.infoLight,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: AppColor.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_sync_rounded, color: AppColor.info, size: 18.sp),
          10.horizontalSpace,
          Expanded(
            child: Text(
              'Cloud database tables pending migration — run 00001_initial_learnova_schema.sql in Supabase SQL Editor.',
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: AppColor.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildObsidianHeroCard({
    required BuildContext context,
    required WidgetRef ref,
    required CareerTrackThemePalette palette,
    required String careerGoal,
    required int matchPct,
    required int masteryPct,
    required String semesterLabel,
    required List<String> topThreeTitles,
  }) {
    final progress = (masteryPct.clamp(0, 100)) / 100.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 20.r),
      decoration: BoxDecoration(
        gradient: palette.heroGradient,
        borderRadius: BorderRadius.circular(24.r),
        boxShadow: [
          BoxShadow(
            color: palette.primary.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: LearnovaBadgePill(
                        label: '${palette.label.toUpperCase()} • $semesterLabel',
                        foregroundColor: AppColor.textOnPrimary,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        icon: palette.icon,
                      ),
                    ),
                    8.horizontalSpace,
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$matchPct% Fit',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textOnPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                16.verticalSpace,
                Text(
                  careerGoal,
                  style: TextStyle(
                    fontSize: 22.sp.clamp(19.0, 26.0),
                    fontWeight: FontWeight.w800,
                    color: AppColor.textOnPrimary,
                    letterSpacing: -0.5,
                    height: 1.2,
                  ),
                ),
                14.verticalSpace,
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Verified Skill Mastery',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AppColor.textOnPrimary.withValues(alpha: 0.78),
                      ),
                    ),
                    Text(
                      '$masteryPct%',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w800,
                        color: palette.accent,
                      ),
                    ),
                  ],
                ),
                7.verticalSpace,
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 7.h,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                  ),
                ),
              ],
            ),
          ),
          if (topThreeTitles.isNotEmpty) ...[
            14.verticalSpace,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.r),
              child: Text(
                'TOP 3 TRACK THEMES',
                style: TextStyle(
                  fontSize: 9.5.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.white.withValues(alpha: 0.65),
                  letterSpacing: 0.6,
                ),
              ),
            ),
            8.verticalSpace,
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 20.r),
              child: Row(
                children: topThreeTitles.map((trackTitle) {
                  final chipPalette = CareerTrackThemePalette.forTrackTitle(
                    trackTitle,
                  );
                  final active = chipPalette.slug == palette.slug;
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () {
                        ref
                            .read(studentProfileProvider.notifier)
                            .updateTargetCareer(trackTitle);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 6.h,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? chipPalette.accent
                              : Colors.white.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: active
                                ? chipPalette.accent
                                : Colors.white.withValues(alpha: 0.18),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8.r,
                              height: 8.r,
                              decoration: BoxDecoration(
                                color: active
                                    ? Colors.white
                                    : chipPalette.primaryLight,
                                shape: BoxShape.circle,
                              ),
                            ),
                            6.horizontalSpace,
                            Text(
                              chipPalette.label,
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColor.textOnPrimary,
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
          16.verticalSpace,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20.r),
            child: Row(
              children: [
                Expanded(
                  child: _buildHeroActionButton(
                    icon: Icons.document_scanner_rounded,
                    label: 'OCR Studio',
                    isPrimary: true,
                    primaryColor: palette.primaryLight,
                    onTap: () => context.push(AppRoutes.ocrScanner),
                  ),
                ),
                10.horizontalSpace,
                Expanded(
                  child: _buildHeroActionButton(
                    icon: Icons.swap_horiz_rounded,
                    label: 'All 3 Tracks',
                    isPrimary: false,
                    primaryColor: palette.primaryLight,
                    onTap: () => context.go(AppRoutes.career),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroActionButton({
    required IconData icon,
    required String label,
    required bool isPrimary,
    required Color primaryColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 10.w),
        decoration: BoxDecoration(
          color: isPrimary
              ? primaryColor
              : Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(13.r),
          border: isPrimary
              ? null
              : Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15.sp, color: AppColor.textOnPrimary),
            6.horizontalSpace,
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColor.textOnPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricBentoTile({
    required String title,
    required String metric,
    required String badgeText,
    required Color badgeBg,
    required Color badgeFg,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: AppColor.cardBorder),
          boxShadow: const [
            BoxShadow(
              color: AppColor.shadow,
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: AppColor.surfaceLight,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(icon, size: 17.sp, color: iconColor),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      color: badgeFg,
                    ),
                  ),
                ),
              ],
            ),
            12.verticalSpace,
            Text(
              metric,
              style: TextStyle(
                fontSize: 24.sp.clamp(20.0, 28.0),
                fontWeight: FontWeight.w900,
                color: AppColor.textPrimary,
                letterSpacing: -0.6,
              ),
            ),
            2.verticalSpace,
            Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColor.textPrimary,
              ),
            ),
            2.verticalSpace,
            Text(
              subtitle,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5.sp,
                color: AppColor.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstantOcrStudioStrip(BuildContext context, WidgetRef ref) {
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: AppColor.accentLight,
                  borderRadius: BorderRadius.circular(11.r),
                ),
                child: Icon(
                  Icons.document_scanner_rounded,
                  color: AppColor.accentSecondary,
                  size: 18.sp,
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Smart Transcript OCR',
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    Text(
                      'Capture, crop & verify semester marks in seconds',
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
          14.verticalSpace,
          Row(
            children: [
              Expanded(
                child: _buildCaptureChip(
                  icon: Icons.camera_alt_outlined,
                  label: 'Camera',
                  isHighlighted: true,
                  onTap: () => AcademicScanActions.openCameraScanner(context),
                ),
              ),
              8.horizontalSpace,
              Expanded(
                child: _buildCaptureChip(
                  icon: Icons.photo_library_outlined,
                  label: 'Gallery',
                  isHighlighted: false,
                  onTap: () => AcademicScanActions.pickGalleryAndCrop(context),
                ),
              ),
              8.horizontalSpace,
              Expanded(
                child: _buildCaptureChip(
                  icon: Icons.picture_as_pdf_outlined,
                  label: 'PDF / File',
                  isHighlighted: false,
                  onTap: () =>
                      AcademicScanActions.pickPdfAndExtract(context, ref),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCaptureChip({
    required IconData icon,
    required String label,
    required bool isHighlighted,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 11.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: isHighlighted ? AppColor.primary : AppColor.surfaceLight,
          borderRadius: BorderRadius.circular(13.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16.sp,
              color: isHighlighted
                  ? AppColor.textOnPrimary
                  : AppColor.textPrimary,
            ),
            6.horizontalSpace,
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                  color: isHighlighted
                      ? AppColor.textOnPrimary
                      : AppColor.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkspaceCard({
    required String id,
    required IconData icon,
    required Color accentColor,
    required Color accentBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return BouncyScaleButton(
      id: id,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(15.r),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: AppColor.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: accentBg,
                    borderRadius: BorderRadius.circular(11.r),
                  ),
                  child: Icon(icon, color: accentColor, size: 18.sp),
                ),
                Icon(
                  Icons.north_east_rounded,
                  size: 15.sp,
                  color: AppColor.textMuted,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
                2.verticalSpace,
                Text(
                  subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
