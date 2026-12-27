import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/marksheet/provider/marksheet_provider.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../../assessments/presentation/screens/skill_quiz_studio_screen.dart';
import '../../../coding_lab/application/code_lab_provider.dart';
import '../../../learning/application/skill_roadmap_lock_provider.dart';
import '../../../profile/presentation/screens/verified_resume_screen.dart';

/// Clean, simple, high-utility Career Readiness Action Checklist tied directly
/// to live OCR grades, roadmap progress, Code Lab XP, and CV generation.
class CareerXaiSimulatorView extends ConsumerWidget {
  const CareerXaiSimulatorView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(activeCareerThemeProvider);
    final student = ref.watch(studentProfileProvider);
    final marksheet = ref.watch(marksheetProvider);
    final roadmap = ref.watch(skillRoadmapLockProvider);
    final codeLab = ref.watch(codeLabProvider);

    final hasTranscript = marksheet.totalCompletedCredits > 0;
    final roadmapDone = roadmap.completedCount > 0;
    final codingDone = codeLab.totalXp > 0;

    final completedSteps = [
      hasTranscript,
      roadmapDone,
      codingDone,
      student.projects.isNotEmpty,
    ].where((b) => b).length;
    final readinessPct = ((completedSteps / 4) * 100).round().clamp(25, 100);

    final market = _marketSnapshot(student.targetCareer);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Clean Readiness Summary Card
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            gradient: palette.heroGradient,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'CAREER READINESS',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      color: palette.accent,
                      letterSpacing: 0.7,
                    ),
                  ),
                  Text(
                    '$readinessPct% Ready',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              6.verticalSpace,
              Text(
                student.targetCareer,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              12.verticalSpace,
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: readinessPct / 100,
                  minHeight: 7.h,
                  backgroundColor: Colors.white.withValues(alpha: 0.16),
                  valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                ),
              ),
              12.verticalSpace,
              Row(
                children: [
                  _miniStat('Entry Salary', market.salary),
                  10.horizontalSpace,
                  _miniStat('Demand', market.demand),
                  10.horizontalSpace,
                  _miniStat('Est. Prep', market.prepTime),
                ],
              ),
            ],
          ),
        ),
        16.verticalSpace,

        Text(
          'Action Checklist',
          style: TextStyle(
            fontSize: 14.5.sp,
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        10.verticalSpace,

        _actionTile(
          icon: Icons.document_scanner_rounded,
          color: palette.primary,
          title: 'Verify Academic Transcript (OCR)',
          subtitle: hasTranscript
              ? 'CGPA ${marksheet.cumulativeCGPA.toStringAsFixed(2)} • ${marksheet.totalCompletedCredits} credits verified'
              : 'Scan your latest marksheet to update career fit',
          done: hasTranscript,
          onTap: () => context.push(AppRoutes.ocrScanner),
        ),
        _actionTile(
          icon: Icons.route_rounded,
          color: AppColor.mastered,
          title: 'Complete Stack Roadmap',
          subtitle:
              '${roadmap.completedCount} of ${roadmap.nodes.length} ${roadmap.activeStackKey} tutorials completed',
          done: roadmap.isCurrentStackMastered,
          onTap: () => context.go(AppRoutes.learn),
        ),
        _actionTile(
          icon: Icons.terminal_rounded,
          color: const Color(0xFF7C3AED),
          title: 'Practice Stack Coding Challenges',
          subtitle: codingDone
              ? '${codeLab.totalXp} XP earned in ${codeLab.activeStack} Code Lab'
              : 'Solve Basic to Advanced problems in your stack',
          done: codingDone,
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                builder: (_) => const SkillQuizStudioScreen(initialTab: 0),
              ),
            );
          },
        ),
        _actionTile(
          icon: Icons.mic_rounded,
          color: AppColor.info,
          title: 'Pass Voice AI Mock Interview',
          subtitle: 'Practice speaking technical answers aloud',
          done: false,
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                builder: (_) => const SkillQuizStudioScreen(initialTab: 1),
              ),
            );
          },
        ),
        _actionTile(
          icon: Icons.qr_code_2_rounded,
          color: AppColor.recruiterAccent,
          title: 'Export Verified PDF Resume & QR',
          subtitle: 'Auto-generate or build your custom ATS CV',
          done: false,
          onTap: () {
            Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                builder: (_) => const VerifiedResumeScreen(),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _miniStat(String label, String value) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 9.5.sp,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
            2.verticalSpace,
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool done,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.all(14.r),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: done
                ? AppColor.mastered.withValues(alpha: 0.45)
                : AppColor.cardBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(9.r),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(icon, color: color, size: 19.r),
            ),
            12.horizontalSpace,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  2.verticalSpace,
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              done ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
              color: done ? AppColor.mastered : AppColor.textMuted,
              size: 20.r,
            ),
          ],
        ),
      ),
    );
  }

  ({String salary, String demand, String prepTime}) _marketSnapshot(
    String track,
  ) {
    final lower = track.toLowerCase();
    if (lower.contains('ai') || lower.contains('machine')) {
      return (salary: '\$900–\$1.5k', demand: 'Very High', prepTime: '4–6 mo');
    }
    if (lower.contains('backend') || lower.contains('cloud')) {
      return (salary: '\$800–\$1.3k', demand: 'Very High', prepTime: '3–5 mo');
    }
    if (lower.contains('ui') || lower.contains('ux')) {
      return (salary: '\$650–\$1.1k', demand: 'High', prepTime: '2–4 mo');
    }
    return (salary: '\$700–\$1.2k', demand: 'Very High', prepTime: '3–4 mo');
  }
}
