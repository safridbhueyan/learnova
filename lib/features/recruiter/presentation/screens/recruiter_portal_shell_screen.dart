import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../authentication/application/auth_controller.dart';
import '../../application/job_ecosystem_provider.dart';
import '../widgets/post_job_sheet.dart';

class _RecruiterUiState {
  final int activeTab; // 0: Overview, 1: Jobs, 2: Applicants, 3: Talent
  final String stageFilter;

  const _RecruiterUiState({
    this.activeTab = 0,
    this.stageFilter = 'All',
  });

  _RecruiterUiState copyWith({int? activeTab, String? stageFilter}) {
    return _RecruiterUiState(
      activeTab: activeTab ?? this.activeTab,
      stageFilter: stageFilter ?? this.stageFilter,
    );
  }
}

class _RecruiterUiNotifier extends Notifier<_RecruiterUiState> {
  @override
  _RecruiterUiState build() => const _RecruiterUiState();

  void setTab(int tab) => state = state.copyWith(activeTab: tab.clamp(0, 3));
  void setStageFilter(String filter) =>
      state = state.copyWith(stageFilter: filter);
}

final _recruiterUiProvider =
    NotifierProvider<_RecruiterUiNotifier, _RecruiterUiState>(
      _RecruiterUiNotifier.new,
    );

class RecruiterPortalShellScreen extends ConsumerWidget {
  const RecruiterPortalShellScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Sign Out?'),
        content: const Text(
          'Are you sure you want to sign out of Learnova Recruiter Hub?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColor.missing),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  Future<void> _showScheduleInterviewDialog(
    BuildContext context,
    WidgetRef ref,
    JobApplicationRecord app,
  ) async {
    final dateCtrl = TextEditingController(text: 'Thu, 02 Jan • 11:00 AM');
    final linkCtrl = TextEditingController(
      text: 'https://meet.google.com/learnova-interview',
    );
    final noteCtrl = TextEditingController(
      text: 'Technical assessment + architecture walkthrough.',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Schedule Interview • ${app.candidateName}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dateCtrl,
                decoration: const InputDecoration(
                  labelText: 'Date & Time',
                  prefixIcon: Icon(Icons.event_rounded),
                ),
              ),
              10.verticalSpace,
              TextField(
                controller: linkCtrl,
                decoration: const InputDecoration(
                  labelText: 'Meeting Link',
                  prefixIcon: Icon(Icons.videocam_rounded),
                ),
              ),
              10.verticalSpace,
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note for Candidate',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColor.recruiterAccent,
            ),
            child: const Text('Send Invite'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(jobEcosystemProvider.notifier).updateApplicationStage(
            applicationId: app.id,
            stage: ApplicationStage.interview,
            interviewSchedule: dateCtrl.text.trim(),
            interviewLink: linkCtrl.text.trim(),
            recruiterNote: noteCtrl.text.trim(),
          );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColor.primaryDark,
            content: Text('Interview invite sent to ${app.candidateName}!'),
          ),
        );
      }
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      dateCtrl.dispose();
      linkCtrl.dispose();
      noteCtrl.dispose();
    });
  }

  Future<void> _pickCompanyLogoQuick(
    BuildContext context,
    WidgetRef ref,
    RecruiterCompanyProfile current,
  ) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Choose Company Logo from Gallery'),
                onTap: () => Navigator.of(sheetCtx).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded),
                title: const Text('Take Photo with Camera'),
                onTap: () => Navigator.of(sheetCtx).pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );
      if (picked != null) {
        ref.read(jobEcosystemProvider.notifier).updateCompanyProfile(
              current.copyWith(logoPath: picked.path),
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColor.primaryDark,
              content: Text('Company logo updated across your job posts!'),
            ),
          );
        }
      }
    } catch (_) {}
  }

  Future<void> _showEditCompanyDialog(
    BuildContext context,
    WidgetRef ref,
    RecruiterCompanyProfile current,
  ) async {
    final nameCtrl = TextEditingController(text: current.companyName);
    final industryCtrl = TextEditingController(text: current.industry);
    final hqCtrl = TextEditingController(text: current.headquarters);
    final webCtrl = TextEditingController(text: current.website);
    final logoPathNotifier = ValueNotifier<String?>(current.logoPath);

    Future<void> pickLogo(ImageSource source) async {
      try {
        final picked = await ImagePicker().pickImage(
          source: source,
          imageQuality: 85,
        );
        if (picked != null) {
          logoPathNotifier.value = picked.path;
        }
      } catch (_) {}
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Edit Company Profile'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ValueListenableBuilder<String?>(
                valueListenable: logoPathNotifier,
                builder: (_, path, _) {
                  final hasFile =
                      path != null &&
                      path.isNotEmpty &&
                      File(path).existsSync();
                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16.r),
                        child: Container(
                          width: 68.r,
                          height: 68.r,
                          color: AppColor.recruiterSubtle,
                          child: hasFile
                              ? Image.file(File(path), fit: BoxFit.cover)
                              : Icon(
                                  Icons.business_rounded,
                                  size: 32.r,
                                  color: AppColor.recruiterAccent,
                                ),
                        ),
                      ),
                      8.verticalSpace,
                      Wrap(
                        spacing: 6.w,
                        alignment: WrapAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: () => pickLogo(ImageSource.gallery),
                            icon: Icon(Icons.photo_library_rounded, size: 15.r),
                            label: const Text('Gallery'),
                          ),
                          TextButton.icon(
                            onPressed: () => pickLogo(ImageSource.camera),
                            icon: Icon(Icons.camera_alt_rounded, size: 15.r),
                            label: const Text('Camera'),
                          ),
                          if (hasFile)
                            TextButton(
                              onPressed: () => logoPathNotifier.value = null,
                              child: const Text(
                                'Remove',
                                style: TextStyle(color: AppColor.missing),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              8.verticalSpace,
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Company Name'),
              ),
              10.verticalSpace,
              TextField(
                controller: industryCtrl,
                decoration: const InputDecoration(labelText: 'Industry'),
              ),
              10.verticalSpace,
              TextField(
                controller: hqCtrl,
                decoration: const InputDecoration(labelText: 'Headquarters'),
              ),
              10.verticalSpace,
              TextField(
                controller: webCtrl,
                decoration: const InputDecoration(labelText: 'Website'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColor.recruiterAccent,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final newLogo = logoPathNotifier.value;
      ref.read(jobEcosystemProvider.notifier).updateCompanyProfile(
            current.copyWith(
              companyName: nameCtrl.text.trim(),
              industry: industryCtrl.text.trim(),
              headquarters: hqCtrl.text.trim(),
              website: webCtrl.text.trim(),
              logoPath: newLogo,
              clearLogo: newLogo == null,
            ),
          );
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      nameCtrl.dispose();
      industryCtrl.dispose();
      hqCtrl.dispose();
      webCtrl.dispose();
      logoPathNotifier.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider);
    final ecosystem = ref.watch(jobEcosystemProvider);
    final ui = ref.watch(_recruiterUiProvider);

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Learnova Recruiter Hub'),
            Text(
              ecosystem.companyProfile.companyName,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
                color: AppColor.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Post New Job',
            onPressed: () async {
              final posted = await PostJobSheet.open(context);
              if (posted == true && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: AppColor.primaryDark,
                    content: Text('Job published live to Student Marketplace!'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => _confirmSignOut(context, ref),
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: switch (ui.activeTab) {
        0 => _buildOverviewTab(
          context,
          ref,
          profileName: profile?.fullName ?? 'Recruiter',
          profileEmail: profile?.email ?? '',
          ecosystem: ecosystem,
        ),
        1 => _buildJobsTab(context, ref, ecosystem: ecosystem),
        2 => _buildApplicantsTab(
          context,
          ref,
          ecosystem: ecosystem,
          stageFilter: ui.stageFilter,
        ),
        _ => _buildTalentTab(context, ref, ecosystem: ecosystem),
      },
      floatingActionButton: ui.activeTab == 1
          ? FloatingActionButton.extended(
              backgroundColor: AppColor.recruiterAccent,
              foregroundColor: Colors.white,
              onPressed: () => PostJobSheet.open(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Post Job'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: ui.activeTab,
        indicatorColor: AppColor.recruiterSubtle,
        onDestinationSelected: (idx) =>
            ref.read(_recruiterUiProvider.notifier).setTab(idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(
              Icons.dashboard_rounded,
              color: AppColor.recruiterAccent,
            ),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: const Icon(Icons.work_outline_rounded),
            selectedIcon: const Icon(
              Icons.work_rounded,
              color: AppColor.recruiterAccent,
            ),
            label: 'Jobs (${ecosystem.jobs.length})',
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline_rounded),
            selectedIcon: const Icon(
              Icons.people_rounded,
              color: AppColor.recruiterAccent,
            ),
            label: 'ATS (${ecosystem.applications.length})',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(
              Icons.auto_awesome_rounded,
              color: AppColor.recruiterAccent,
            ),
            label: 'Talent AI',
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewTab(
    BuildContext context,
    WidgetRef ref, {
    required String profileName,
    required String profileEmail,
    required JobEcosystemState ecosystem,
  }) {
    final activeJobs = ecosystem.jobs.where((j) => j.isActive).length;
    final totalApps = ecosystem.applications.length;
    final shortlisted = ecosystem.applications
        .where((a) => a.stage == ApplicationStage.shortlisted)
        .length;
    final interviews = ecosystem.applications
        .where((a) => a.stage == ApplicationStage.interview)
        .length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Hero Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF0D9488)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LearnovaBadgePill(
                      label: 'VERIFIED RECRUITER',
                      foregroundColor: AppColor.mastered,
                      backgroundColor: AppColor.masteredLight,
                      icon: Icons.verified_rounded,
                    ),
                  ],
                ),
                12.verticalSpace,
                Text(
                  'Welcome, $profileName',
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                4.verticalSpace,
                Text(
                  profileEmail,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
                14.verticalSpace,
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => PostJobSheet.open(context),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Post New Job'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColor.primaryDark,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                      ),
                    ),
                    10.horizontalSpace,
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(_recruiterUiProvider.notifier).setTab(2),
                        icon: const Icon(
                          Icons.people_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                        label: const Text(
                          'Review ATS',
                          style: TextStyle(color: Colors.white),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          16.verticalSpace,

          // 2x2 KPI Bento Grid
          Row(
            children: [
              _kpiTile('Active Jobs', '$activeJobs', AppColor.recruiterAccent),
              10.horizontalSpace,
              _kpiTile('Applicants', '$totalApps', AppColor.primary),
            ],
          ),
          10.verticalSpace,
          Row(
            children: [
              _kpiTile(
                'Shortlisted',
                '$shortlisted',
                AppColor.needsImprovement,
              ),
              10.horizontalSpace,
              _kpiTile('Interviews', '$interviews', AppColor.info),
            ],
          ),
          18.verticalSpace,

          // Company Profile Card
          Container(
            padding: EdgeInsets.all(16.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickCompanyLogoQuick(
                        context,
                        ref,
                        ecosystem.companyProfile,
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: Container(
                              width: 46.r,
                              height: 46.r,
                              color: AppColor.recruiterSubtle,
                              child: ecosystem.companyProfile.logoPath != null &&
                                      File(
                                        ecosystem.companyProfile.logoPath!,
                                      ).existsSync()
                                  ? Image.file(
                                      File(ecosystem.companyProfile.logoPath!),
                                      fit: BoxFit.cover,
                                    )
                                  : Icon(
                                      Icons.business_rounded,
                                      color: AppColor.recruiterAccent,
                                      size: 24.r,
                                    ),
                            ),
                          ),
                          Positioned(
                            right: -4.r,
                            bottom: -4.r,
                            child: Container(
                              padding: EdgeInsets.all(3.r),
                              decoration: BoxDecoration(
                                color: AppColor.recruiterAccent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColor.surface,
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                Icons.camera_alt_rounded,
                                size: 10.r,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    12.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Company Profile',
                            style: TextStyle(
                              fontSize: 15.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColor.textPrimary,
                            ),
                          ),
                          Text(
                            'Tap logo to upload company image',
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showEditCompanyDialog(
                        context,
                        ref,
                        ecosystem.companyProfile,
                      ),
                      child: const Text('Edit'),
                    ),
                  ],
                ),
                8.verticalSpace,
                Text(
                  ecosystem.companyProfile.companyName,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
                4.verticalSpace,
                Text(
                  '${ecosystem.companyProfile.industry} • ${ecosystem.companyProfile.headquarters}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColor.textSecondary,
                  ),
                ),
                6.verticalSpace,
                Text(
                  ecosystem.companyProfile.bio,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColor.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiTile(String label, String value, Color accent) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(15.r),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AppColor.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
            ),
            3.verticalSpace,
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: AppColor.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJobsTab(
    BuildContext context,
    WidgetRef ref, {
    required JobEcosystemState ecosystem,
  }) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 84.h),
      itemCount: ecosystem.jobs.length,
      itemBuilder: (context, index) {
        final job = ecosystem.jobs[index];
        final applicantCount = ecosystem.applications
            .where((a) => a.jobId == job.id)
            .length;
        return Container(
          margin: EdgeInsets.only(bottom: 12.h),
          padding: EdgeInsets.all(15.r),
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColor.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (job.bannerImagePath != null &&
                  job.bannerImagePath!.isNotEmpty &&
                  File(job.bannerImagePath!).existsSync()) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.file(
                    File(job.bannerImagePath!),
                    width: double.infinity,
                    height: 125.h,
                    fit: BoxFit.cover,
                  ),
                ),
                10.verticalSpace,
              ],
              Row(
                children: [
                  if (job.companyLogoUrl != null &&
                      job.companyLogoUrl!.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10.r),
                      child: SizedBox(
                        width: 38.r,
                        height: 38.r,
                        child: job.companyLogoUrl!.startsWith('http')
                            ? CachedNetworkImage(
                                imageUrl: job.companyLogoUrl!,
                                fit: BoxFit.cover,
                                errorWidget: (_, _, _) => Container(
                                  color: AppColor.recruiterSubtle,
                                  child: Icon(
                                    Icons.business_rounded,
                                    size: 18.r,
                                    color: AppColor.recruiterAccent,
                                  ),
                                ),
                              )
                            : File(job.companyLogoUrl!).existsSync()
                                ? Image.file(
                                    File(job.companyLogoUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    color: AppColor.recruiterSubtle,
                                    child: Icon(
                                      Icons.business_rounded,
                                      size: 18.r,
                                      color: AppColor.recruiterAccent,
                                    ),
                                  ),
                      ),
                    ),
                    10.horizontalSpace,
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                          ),
                        ),
                        2.verticalSpace,
                        Text(
                          '${job.careerTrack} • ${job.type} • ${job.workMode}',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: job.isActive
                          ? AppColor.masteredLight
                          : AppColor.warningLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      job.isActive ? 'Live' : 'Paused',
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w800,
                        color: job.isActive
                            ? AppColor.mastered
                            : AppColor.warning,
                      ),
                    ),
                  ),
                ],
              ),
              8.verticalSpace,
              Text(
                '${job.salaryRange} • Deadline: ${job.deadline} • $applicantCount applicant(s)',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColor.textSecondary,
                ),
              ),
              10.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => ref
                          .read(jobEcosystemProvider.notifier)
                          .toggleJobActiveStatus(job.id),
                      icon: Icon(
                        job.isActive
                            ? Icons.pause_circle_outline_rounded
                            : Icons.play_circle_outline_rounded,
                        size: 16.r,
                      ),
                      label: Text(job.isActive ? 'Pause' : 'Reopen'),
                    ),
                  ),
                  8.horizontalSpace,
                  IconButton(
                    tooltip: 'Delete Job',
                    onPressed: () => ref
                        .read(jobEcosystemProvider.notifier)
                        .deleteJob(job.id),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColor.missing,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildApplicantsTab(
    BuildContext context,
    WidgetRef ref, {
    required JobEcosystemState ecosystem,
    required String stageFilter,
  }) {
    final stages = [
      'All',
      ...ApplicationStage.values.map((e) => e.label),
    ];
    final filtered = stageFilter == 'All'
        ? ecosystem.applications
        : ecosystem.applications
              .where((a) => a.stage.label == stageFilter)
              .toList();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 6.h),
          child: Row(
            children: stages.map((label) {
              final active = label == stageFilter;
              return Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: ChoiceChip(
                  label: Text(label, style: TextStyle(fontSize: 11.sp)),
                  selected: active,
                  selectedColor: AppColor.recruiterAccent,
                  labelStyle: TextStyle(
                    color: active ? Colors.white : AppColor.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => ref
                      .read(_recruiterUiProvider.notifier)
                      .setStageFilter(label),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 28.h),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final app = filtered[index];
              return Container(
                margin: EdgeInsets.only(bottom: 14.h),
                padding: EdgeInsets.all(15.r),
                decoration: BoxDecoration(
                  color: AppColor.surface,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: AppColor.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20.r,
                          backgroundColor: AppColor.recruiterSubtle,
                          child: Text(
                            app.candidateName.isNotEmpty
                                ? app.candidateName[0].toUpperCase()
                                : 'C',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColor.recruiterAccent,
                            ),
                          ),
                        ),
                        10.horizontalSpace,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.candidateName,
                                style: TextStyle(
                                  fontSize: 14.5.sp,
                                  fontWeight: FontWeight.w800,
                                  color: AppColor.textPrimary,
                                ),
                              ),
                              Text(
                                '${app.candidateUniversity} • CGPA ${app.candidateCgpa.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        LearnovaBadgePill(
                          label: '${app.matchScore}% Match',
                          foregroundColor: AppColor.mastered,
                          backgroundColor: AppColor.masteredLight,
                        ),
                      ],
                    ),
                    8.verticalSpace,
                    Text(
                      'Applied for: ${app.jobTitle}  •  Stage: ${app.stage.label}',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.recruiterAccent,
                      ),
                    ),
                    6.verticalSpace,
                    Text(
                      app.coverLetter,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppColor.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    8.verticalSpace,
                    Text(
                      'CV: ${app.cvFileName}  •  Portfolio: ${app.portfolioUrl}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        color: AppColor.textMuted,
                      ),
                    ),
                    12.verticalSpace,
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 8.h,
                      children: [
                        _atsActionBtn(
                          label: 'Shortlist',
                          color: AppColor.needsImprovement,
                          onTap: () => ref
                              .read(jobEcosystemProvider.notifier)
                              .updateApplicationStage(
                                applicationId: app.id,
                                stage: ApplicationStage.shortlisted,
                                recruiterNote: 'Shortlisted for hiring review.',
                              ),
                        ),
                        _atsActionBtn(
                          label: 'Schedule Interview',
                          color: AppColor.info,
                          onTap: () => _showScheduleInterviewDialog(
                            context,
                            ref,
                            app,
                          ),
                        ),
                        _atsActionBtn(
                          label: 'Offer',
                          color: AppColor.mastered,
                          onTap: () => ref
                              .read(jobEcosystemProvider.notifier)
                              .updateApplicationStage(
                                applicationId: app.id,
                                stage: ApplicationStage.offer,
                                recruiterNote:
                                    'Congratulations! Offer letter ready.',
                              ),
                        ),
                        _atsActionBtn(
                          label: 'Reject',
                          color: AppColor.missing,
                          onTap: () => ref
                              .read(jobEcosystemProvider.notifier)
                              .updateApplicationStage(
                                applicationId: app.id,
                                stage: ApplicationStage.rejected,
                                recruiterNote:
                                    'Thank you for applying; moving forward with other candidates.',
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _atsActionBtn({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(10.r),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.sp,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ),
    );
  }

  Widget _buildTalentTab(
    BuildContext context,
    WidgetRef ref, {
    required JobEcosystemState ecosystem,
  }) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 28.h),
      itemCount: ecosystem.talentPool.length,
      itemBuilder: (context, index) {
        final student = ecosystem.talentPool[index];
        return Container(
          margin: EdgeInsets.only(bottom: 14.h),
          padding: EdgeInsets.all(15.r),
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColor.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          student.fullName,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                          ),
                        ),
                        2.verticalSpace,
                        Text(
                          '${student.university} • ${student.semester} • CGPA ${student.cgpa.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  LearnovaBadgePill(
                    label: '${student.readinessScore}% Ready',
                    foregroundColor: AppColor.mastered,
                    backgroundColor: AppColor.masteredLight,
                  ),
                ],
              ),
              8.verticalSpace,
              Text(
                'Track: ${student.primaryTrack} • Roadmap: ${student.roadmapCompleted}/${student.roadmapTotal} completed',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColor.recruiterAccent,
                ),
              ),
              8.verticalSpace,
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                children: student.verifiedSkills
                    .map(
                      (s) => Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.recruiterSubtle,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          s,
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColor.recruiterAccent,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              12.verticalSpace,
              LearnovaPrimaryButton(
                id: 'invite_talent_${student.id}',
                label: student.invited
                    ? 'Invitation Sent'
                    : 'Invite to Apply',
                backgroundColor: student.invited
                    ? AppColor.mastered
                    : AppColor.recruiterAccent,
                leadingIcon: student.invited
                    ? Icons.check_circle_rounded
                    : Icons.send_rounded,
                onPressed: student.invited
                    ? null
                    : () {
                        ref
                            .read(jobEcosystemProvider.notifier)
                            .inviteTalentCandidate(student.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColor.primaryDark,
                            content: Text(
                              'Interview / application invitation sent to ${student.fullName}!',
                            ),
                          ),
                        );
                      },
              ),
            ],
          ),
        );
      },
    );
  }
}
