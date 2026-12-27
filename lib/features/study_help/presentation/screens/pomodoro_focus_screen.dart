import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../../learning/application/skill_roadmap_lock_provider.dart';
import '../../application/pomodoro_focus_provider.dart';

class PomodoroFocusScreen extends ConsumerWidget {
  const PomodoroFocusScreen({super.key});

  static const _dayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(pomodoroFocusProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final student = ref.watch(studentProfileProvider);
    final roadmap = ref.watch(skillRoadmapLockProvider);

    final activeNodeTitle = roadmap.topThreeSkillsToLearn.isNotEmpty
        ? roadmap.topThreeSkillsToLearn.first.skillName
        : student.targetCareer;

    final maxVal = timer.weeklyMinutes
        .fold<int>(60, (max, v) => v > max ? v : max)
        .toDouble();

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Focus Timer & Analytics'),
        actions: [
          Container(
            margin: EdgeInsets.only(right: 14.w),
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
            decoration: BoxDecoration(
              color: AppColor.warningLight,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 15.r,
                  color: AppColor.warning,
                ),
                4.horizontalSpace,
                Text(
                  '${timer.dailyStreakDays}d Streak',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.warning,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 32.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Mode Preset Pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: PomodoroMode.values.map((m) {
                  final active = m == timer.mode;
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: ChoiceChip(
                      label: Text(m.label, style: TextStyle(fontSize: 11.5.sp)),
                      selected: active,
                      selectedColor: palette.primary,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : AppColor.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) =>
                          ref.read(pomodoroFocusProvider.notifier).setMode(m),
                    ),
                  );
                }).toList(),
              ),
            ),
            16.verticalSpace,

            // Circular Countdown Card
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(22.r),
              decoration: BoxDecoration(
                gradient: palette.heroGradient,
                borderRadius: BorderRadius.circular(24.r),
              ),
              child: Column(
                children: [
                  LearnovaBadgePill(
                    label: 'FOCUSING ON: ${student.targetCareer.toUpperCase()}',
                    foregroundColor: palette.accent,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    icon: Icons.track_changes_rounded,
                  ),
                  8.verticalSpace,
                  Text(
                    activeNodeTitle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  20.verticalSpace,
                  CircularPercentIndicator(
                    radius: 92.r,
                    lineWidth: 11.r,
                    percent: timer.progressRatio,
                    animation: false,
                    circularStrokeCap: CircularStrokeCap.round,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    progressColor: timer.mode.isFocus
                        ? palette.accent
                        : AppColor.info,
                    center: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          timer.formattedClock,
                          style: TextStyle(
                            fontSize: 34.sp,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 1.0,
                          ),
                        ),
                        4.verticalSpace,
                        Text(
                          timer.isRunning ? 'In Focus' : timer.mode.label,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                  22.verticalSpace,
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => ref
                              .read(pomodoroFocusProvider.notifier)
                              .toggleStartPause(),
                          icon: Icon(
                            timer.isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 20,
                          ),
                          label: Text(timer.isRunning ? 'Pause' : 'Start Focus'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 13.h),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                        ),
                      ),
                      10.horizontalSpace,
                      IconButton.filledTonal(
                        tooltip: 'Reset Timer',
                        onPressed: () => ref
                            .read(pomodoroFocusProvider.notifier)
                            .resetTimer(),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                  10.verticalSpace,
                  TextButton.icon(
                    onPressed: () async {
                      await ref
                          .read(pomodoroFocusProvider.notifier)
                          .completeAndLogNow();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: palette.primaryDark,
                            content: const Text(
                              'Focus session logged to your 7-day study analytics!',
                            ),
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      Icons.check_circle_outline_rounded,
                      size: 16.r,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                    label: Text(
                      'Complete & Log Session Now',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            18.verticalSpace,

            // 7-Day Weekly Study Analytics Card
            Container(
              padding: EdgeInsets.all(16.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '7-Day Study Activity',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      Text(
                        '${timer.totalWeeklyHours.toStringAsFixed(1)} hrs • ${timer.completedSessions} sessions',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                          color: palette.primary,
                        ),
                      ),
                    ],
                  ),
                  16.verticalSpace,
                  SizedBox(
                    height: 155.h,
                    child: BarChart(
                      BarChartData(
                        maxY: maxVal + 15,
                        borderData: FlBorderData(show: false),
                        gridData: const FlGridData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, _) {
                                final idx = val.toInt().clamp(0, 6);
                                return Padding(
                                  padding: EdgeInsets.only(top: 6.h),
                                  child: Text(
                                    _dayLabels[idx],
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.textSecondary,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(7, (i) {
                          final isToday = i == (DateTime.now().weekday - 1);
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: timer.weeklyMinutes[i].toDouble(),
                                width: 18.w,
                                borderRadius: BorderRadius.circular(6.r),
                                color: isToday
                                    ? palette.accent
                                    : palette.primary.withValues(alpha: 0.65),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
