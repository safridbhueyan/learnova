import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../features/assessments/presentation/screens/skill_quiz_studio_screen.dart';
import '../../../../features/recruiter/application/job_ecosystem_provider.dart';
import '../../../core/models/job_match_model.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../student_profile/provider/student_profile_provider.dart';
import 'widgets/job_apply_sheet.dart';

class JobDetailScreen extends ConsumerWidget {
  final JobMatchModel job;

  const JobDetailScreen({super.key, required this.job});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(activeCareerThemeProvider);
    final ecosystem = ref.watch(jobEcosystemProvider);
    final student = ref.watch(studentProfileProvider);

    final isSaved = ecosystem.isSaved(job.id);
    final existingApp = ecosystem.applicationForJob(job.id, student.email);
    final scoreColor = job.matchPercentage >= 85
        ? AppColor.mastered
        : (job.matchPercentage >= 70 ? palette.primary : AppColor.warning);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Job Details'),
        actions: [
          IconButton(
            tooltip: isSaved ? 'Remove Bookmark' : 'Save Job',
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: isSaved ? palette.primary : null,
            ),
            onPressed: () =>
                ref.read(jobEcosystemProvider.notifier).toggleSaveJob(job.id),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 32.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(18.r),
              decoration: BoxDecoration(
                gradient: palette.heroGradient,
                borderRadius: BorderRadius.circular(22.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12.r),
                        child: Container(
                          width: 44.r,
                          height: 44.r,
                          color: Colors.white.withValues(alpha: 0.14),
                          child: job.companyLogoUrl != null &&
                                  job.companyLogoUrl!.isNotEmpty
                              ? (job.companyLogoUrl!.startsWith('http')
                                    ? CachedNetworkImage(
                                        imageUrl: job.companyLogoUrl!,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) => Center(
                                          child: Text(
                                            job.company.isNotEmpty
                                                ? job.company[0].toUpperCase()
                                                : 'C',
                                            style: TextStyle(
                                              fontSize: 18.sp,
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      )
                                    : File(job.companyLogoUrl!).existsSync()
                                        ? Image.file(
                                            File(job.companyLogoUrl!),
                                            fit: BoxFit.cover,
                                          )
                                        : Center(
                                            child: Text(
                                              job.company.isNotEmpty
                                                  ? job.company[0].toUpperCase()
                                                  : 'C',
                                              style: TextStyle(
                                                fontSize: 18.sp,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ))
                              : Center(
                                  child: Text(
                                    job.company.isNotEmpty
                                        ? job.company[0].toUpperCase()
                                        : 'C',
                                    style: TextStyle(
                                      fontSize: 18.sp,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      10.horizontalSpace,
                      LearnovaBadgePill(
                        label: '${job.matchPercentage}% AI MATCH',
                        foregroundColor: Colors.white,
                        backgroundColor: scoreColor,
                        icon: Icons.auto_awesome_rounded,
                      ),
                      const Spacer(),
                      if (job.isPostedByRecruiter)
                        LearnovaBadgePill(
                          label: 'VERIFIED',
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white.withValues(alpha: 0.16),
                        ),
                    ],
                  ),
                  12.verticalSpace,
                  Text(
                    job.title,
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  4.verticalSpace,
                  Text(
                    '${job.company} • ${job.location} (${job.workMode})',
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  12.verticalSpace,
                  Wrap(
                    spacing: 8.w,
                    runSpacing: 6.h,
                    children: [
                      _heroChip(job.salaryRange),
                      _heroChip(job.type),
                      _heroChip(job.experienceLevel),
                      _heroChip('Due: ${job.deadline}'),
                    ],
                  ),
                ],
              ),
            ),
            if (job.bannerImagePath != null &&
                job.bannerImagePath!.isNotEmpty &&
                File(job.bannerImagePath!).existsSync()) ...[
              14.verticalSpace,
              ClipRRect(
                borderRadius: BorderRadius.circular(18.r),
                child: Image.file(
                  File(job.bannerImagePath!),
                  width: double.infinity,
                  height: 185.h,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            16.verticalSpace,

            // AI Compatibility Explanation
            Container(
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: palette.primarySubtle,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    color: palette.primary,
                    size: 18.r,
                  ),
                  10.horizontalSpace,
                  Expanded(
                    child: Text(
                      job.aiMatchingNote,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: AppColor.textPrimary,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            16.verticalSpace,

            // Role Description
            _cardSection(
              title: 'About This Role',
              child: Text(
                job.description,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColor.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
            14.verticalSpace,

            // Transparent Skill Coverage
            _cardSection(
              title: 'Skill Compatibility Breakdown',
              child: Wrap(
                spacing: 7.w,
                runSpacing: 7.h,
                children: [
                  ...job.matchingSkills.map((s) => _skillPill(s, matched: true)),
                  ...job.missingSkills.map((s) => _skillPill(s, matched: false)),
                ],
              ),
            ),
            20.verticalSpace,

            // Apply & Prep Actions
            if (existingApp != null)
              LearnovaOutlinedButton(
                id: 'detail_applied_${job.id}',
                label: 'Application Status: ${existingApp.stage.label}',
                leadingIcon: Icons.check_circle_rounded,
                onPressed: null,
              )
            else
              LearnovaPrimaryButton(
                id: 'detail_apply_${job.id}',
                label: 'Apply Now with AI Cover Letter',
                backgroundColor: palette.primary,
                leadingIcon: Icons.send_rounded,
                onPressed: () async {
                  final ok = await JobApplySheet.open(context, job: job);
                  if (ok == true && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: palette.primaryDark,
                        content: Text('Application submitted to ${job.company}!'),
                      ),
                    );
                  }
                },
              ),
            10.verticalSpace,
            LearnovaOutlinedButton(
              id: 'detail_mock_prep_${job.id}',
              label: 'Practice AI Mock Interview for This Role',
              leadingIcon: Icons.mic_rounded,
              onPressed: () {
                Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SkillQuizStudioScreen(initialTab: 1),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroChip(String text) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5.sp,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _cardSection({required String title, required Widget child}) {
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

  Widget _skillPill(String skill, {required bool matched}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: matched ? AppColor.masteredLight : AppColor.missingLight,
        borderRadius: BorderRadius.circular(9.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            matched ? Icons.check_rounded : Icons.add_circle_outline_rounded,
            size: 12.r,
            color: matched ? AppColor.mastered : AppColor.missing,
          ),
          4.horizontalSpace,
          Text(
            skill,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: matched ? AppColor.mastered : AppColor.missing,
            ),
          ),
        ],
      ),
    );
  }
}
