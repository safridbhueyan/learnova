import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../features/assessments/presentation/screens/skill_quiz_studio_screen.dart';
import '../../../../features/recruiter/application/job_ecosystem_provider.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/models/job_match_model.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../student_profile/provider/student_profile_provider.dart';
import 'widgets/job_apply_sheet.dart';

class _JobMarketUiState {
  final int activeTab; // 0: Discover, 1: Saved, 2: My Applications
  final String filterChip;
  final String searchQuery;

  const _JobMarketUiState({
    this.activeTab = 0,
    this.filterChip = 'All',
    this.searchQuery = '',
  });

  _JobMarketUiState copyWith({
    int? activeTab,
    String? filterChip,
    String? searchQuery,
  }) {
    return _JobMarketUiState(
      activeTab: activeTab ?? this.activeTab,
      filterChip: filterChip ?? this.filterChip,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class _JobMarketUiNotifier extends Notifier<_JobMarketUiState> {
  @override
  _JobMarketUiState build() => const _JobMarketUiState();

  void setTab(int tab) => state = state.copyWith(activeTab: tab.clamp(0, 2));
  void setFilter(String chip) => state = state.copyWith(filterChip: chip);
  void setSearch(String q) => state = state.copyWith(searchQuery: q);
}

final _jobMarketUiProvider =
    NotifierProvider<_JobMarketUiNotifier, _JobMarketUiState>(
      _JobMarketUiNotifier.new,
    );

class JobMatchingScreen extends ConsumerWidget {
  const JobMatchingScreen({super.key});

  static const List<String> _filters = [
    'All',
    'Remote',
    'Internship',
    'Full-Time',
    'Flutter',
    'Backend',
    'Machine Learning',
    'UI/UX',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scoredJobs = ref.watch(scoredStudentJobsProvider);
    final ecosystem = ref.watch(jobEcosystemProvider);
    final student = ref.watch(studentProfileProvider);
    final ui = ref.watch(_jobMarketUiProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    final myApplications = ecosystem.applications
        .where(
          (a) =>
              a.candidateEmail.toLowerCase() == student.email.toLowerCase(),
        )
        .toList();

    final savedJobs = scoredJobs
        .where((j) => ecosystem.savedJobIds.contains(j.id))
        .toList();

    final discoveredJobs = scoredJobs.where((j) {
      final q = ui.searchQuery.trim().toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          j.title.toLowerCase().contains(q) ||
          j.company.toLowerCase().contains(q) ||
          j.careerTrack.toLowerCase().contains(q) ||
          j.requiredSkills.any((s) => s.toLowerCase().contains(q));
      final f = ui.filterChip.toLowerCase();
      final matchesFilter =
          f == 'all' ||
          j.type.toLowerCase().contains(f) ||
          j.workMode.toLowerCase().contains(f) ||
          j.careerTrack.toLowerCase().contains(f);
      return matchesQuery && matchesFilter;
    }).toList();

    return Scaffold(
      backgroundColor: palette.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 10.h),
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
                              'Job Marketplace',
                              style: TextStyle(
                                fontSize: 22.sp.clamp(19.0, 26.0),
                                fontWeight: FontWeight.w800,
                                color: AppColor.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                            2.verticalSpace,
                            Text(
                              'Live AI skill matching for ${student.targetCareer}',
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
                      // Quick launch Interview & Quiz Prep
                      GestureDetector(
                        onTap: () {
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const SkillQuizStudioScreen(
                                initialTab: 1,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 11.w,
                            vertical: 7.h,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primarySubtle,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: palette.primary.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.mic_rounded,
                                size: 15.r,
                                color: palette.primary,
                              ),
                              5.horizontalSpace,
                              Text(
                                'Mock Prep',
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
                    ],
                  ),
                  12.verticalSpace,

                  // 3-Tab Segmented Switcher
                  Container(
                    padding: EdgeInsets.all(4.r),
                    decoration: BoxDecoration(
                      color: AppColor.surface,
                      borderRadius: BorderRadius.circular(15.r),
                      border: Border.all(color: AppColor.cardBorder),
                    ),
                    child: Row(
                      children: [
                        _tabButton(
                          label: 'Discover (${scoredJobs.length})',
                          selected: ui.activeTab == 0,
                          color: palette.primary,
                          onTap: () =>
                              ref.read(_jobMarketUiProvider.notifier).setTab(0),
                        ),
                        _tabButton(
                          label: 'Saved (${savedJobs.length})',
                          selected: ui.activeTab == 1,
                          color: palette.primary,
                          onTap: () =>
                              ref.read(_jobMarketUiProvider.notifier).setTab(1),
                        ),
                        _tabButton(
                          label: 'Applied (${myApplications.length})',
                          selected: ui.activeTab == 2,
                          color: palette.primary,
                          onTap: () =>
                              ref.read(_jobMarketUiProvider.notifier).setTab(2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Tab Body
            Expanded(
              child: switch (ui.activeTab) {
                0 => _buildDiscoverTab(
                  context,
                  ref,
                  jobs: discoveredJobs,
                  ecosystem: ecosystem,
                  studentEmail: student.email,
                  ui: ui,
                  palette: palette,
                ),
                1 => _buildSavedTab(
                  context,
                  ref,
                  savedJobs: savedJobs,
                  ecosystem: ecosystem,
                  studentEmail: student.email,
                  palette: palette,
                ),
                _ => _buildApplicationsTab(
                  context,
                  applications: myApplications,
                  palette: palette,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabButton({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(vertical: 9.h),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(11.r),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                color: selected
                    ? AppColor.textOnPrimary
                    : AppColor.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDiscoverTab(
    BuildContext context,
    WidgetRef ref, {
    required List<JobMatchModel> jobs,
    required JobEcosystemState ecosystem,
    required String studentEmail,
    required _JobMarketUiState ui,
    required CareerTrackThemePalette palette,
  }) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          TextField(
            onChanged: (v) =>
                ref.read(_jobMarketUiProvider.notifier).setSearch(v),
            style: TextStyle(fontSize: 13.sp, color: AppColor.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search roles, companies, or skills (e.g. Flutter, NestJS)...',
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 20.r,
                color: AppColor.textMuted,
              ),
              fillColor: AppColor.surface,
            ),
          ),
          12.verticalSpace,

          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: _filters.map((f) {
                final selected = f == ui.filterChip;
                return Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: GestureDetector(
                    onTap: () =>
                        ref.read(_jobMarketUiProvider.notifier).setFilter(f),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: EdgeInsets.symmetric(
                        horizontal: 13.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? palette.primary : AppColor.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: selected
                              ? palette.primary
                              : AppColor.cardBorder,
                        ),
                      ),
                      child: Text(
                        f,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? AppColor.textOnPrimary
                              : AppColor.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          14.verticalSpace,

          if (jobs.isEmpty)
            _emptyState(
              icon: Icons.work_off_outlined,
              title: 'No matching roles found',
              subtitle: 'Try clearing your search or switching stack filters.',
            )
          else
            ...List.generate(jobs.length, (i) {
              final job = jobs[i];
              return SlideFadeEntrance(
                key: ValueKey(job.id),
                delay: Duration(milliseconds: (i * 55).clamp(0, 300)),
                child: _EnhancedJobCard(
                  job: job,
                  isSaved: ecosystem.isSaved(job.id),
                  existingApplication: ecosystem.applicationForJob(
                    job.id,
                    studentEmail,
                  ),
                  palette: palette,
                  onToggleSave: () => ref
                      .read(jobEcosystemProvider.notifier)
                      .toggleSaveJob(job.id),
                  onApply: () async {
                    final submitted = await JobApplySheet.open(
                      context,
                      job: job,
                    );
                    if (submitted == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: palette.primaryDark,
                          content: Text(
                            'Application sent to ${job.company}! Track live status in Applied.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildSavedTab(
    BuildContext context,
    WidgetRef ref, {
    required List<JobMatchModel> savedJobs,
    required JobEcosystemState ecosystem,
    required String studentEmail,
    required CareerTrackThemePalette palette,
  }) {
    if (savedJobs.isEmpty) {
      return Center(
        child: _emptyState(
          icon: Icons.bookmark_border_rounded,
          title: 'No saved roles yet',
          subtitle: 'Bookmark roles from Discover to compare and apply later.',
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      itemCount: savedJobs.length,
      itemBuilder: (context, index) {
        final job = savedJobs[index];
        return _EnhancedJobCard(
          job: job,
          isSaved: true,
          existingApplication: ecosystem.applicationForJob(
            job.id,
            studentEmail,
          ),
          palette: palette,
          onToggleSave: () =>
              ref.read(jobEcosystemProvider.notifier).toggleSaveJob(job.id),
          onApply: () => JobApplySheet.open(context, job: job),
        );
      },
    );
  }

  Widget _buildApplicationsTab(
    BuildContext context, {
    required List<JobApplicationRecord> applications,
    required CareerTrackThemePalette palette,
  }) {
    if (applications.isEmpty) {
      return Center(
        child: _emptyState(
          icon: Icons.assignment_outlined,
          title: 'No applications submitted yet',
          subtitle:
              'Apply to any matched role with your CV & AI Cover Letter to track recruiter updates live.',
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      itemCount: applications.length,
      itemBuilder: (context, index) {
        final app = applications[index];
        final stageColor = _stageColor(app.stage);
        return Container(
          margin: EdgeInsets.only(bottom: 14.h),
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          app.jobTitle,
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.textPrimary,
                          ),
                        ),
                        2.verticalSpace,
                        Text(
                          '${app.company} • ${app.matchScore}% AI Match',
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
                      horizontal: 10.w,
                      vertical: 5.h,
                    ),
                    decoration: BoxDecoration(
                      color: stageColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      app.stage.label,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w800,
                        color: stageColor,
                      ),
                    ),
                  ),
                ],
              ),
              12.verticalSpace,
              // Visual Stage Stepper
              Row(
                children: [
                  _stageDot('Applied', true, palette.primary),
                  _stageLine(
                    app.stage.index >= ApplicationStage.shortlisted.index &&
                        app.stage != ApplicationStage.rejected,
                    palette.primary,
                  ),
                  _stageDot(
                    'Shortlist',
                    app.stage.index >= ApplicationStage.shortlisted.index &&
                        app.stage != ApplicationStage.rejected,
                    palette.primary,
                  ),
                  _stageLine(
                    app.stage.index >= ApplicationStage.interview.index &&
                        app.stage != ApplicationStage.rejected,
                    palette.primary,
                  ),
                  _stageDot(
                    'Interview',
                    app.stage.index >= ApplicationStage.interview.index &&
                        app.stage != ApplicationStage.rejected,
                    palette.primary,
                  ),
                  _stageLine(
                    app.stage == ApplicationStage.offer,
                    AppColor.mastered,
                  ),
                  _stageDot(
                    'Offer',
                    app.stage == ApplicationStage.offer,
                    AppColor.mastered,
                  ),
                ],
              ),
              if (app.interviewSchedule != null) ...[
                12.verticalSpace,
                Container(
                  padding: EdgeInsets.all(12.r),
                  decoration: BoxDecoration(
                    color: AppColor.infoLight,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_available_rounded,
                        color: AppColor.info,
                        size: 18.r,
                      ),
                      8.horizontalSpace,
                      Expanded(
                        child: Text(
                          'Interview: ${app.interviewSchedule}',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColor.textPrimary,
                          ),
                        ),
                      ),
                      if (app.interviewLink != null)
                        GestureDetector(
                          onTap: () async {
                            final uri = Uri.tryParse(app.interviewLink!);
                            if (uri != null) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                          child: Text(
                            'Join',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColor.info,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (app.recruiterNote != null &&
                  app.recruiterNote!.isNotEmpty) ...[
                10.verticalSpace,
                Text(
                  'Recruiter Note: ${app.recruiterNote}',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontStyle: FontStyle.italic,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
              10.verticalSpace,
              Text(
                'Attached CV: ${app.cvFileName}',
                style: TextStyle(
                  fontSize: 11.sp,
                  color: AppColor.textMuted,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stageDot(String label, bool active, Color color) {
    return Column(
      children: [
        Container(
          width: 14.r,
          height: 14.r,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? color : AppColor.surfaceLight,
            border: Border.all(
              color: active ? color : AppColor.cardBorder,
              width: 1.5,
            ),
          ),
          child: active
              ? Icon(Icons.check_rounded, size: 9.r, color: Colors.white)
              : null,
        ),
        4.verticalSpace,
        Text(
          label,
          style: TextStyle(
            fontSize: 9.sp,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColor.textPrimary : AppColor.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _stageLine(bool active, Color color) {
    return Expanded(
      child: Container(
        height: 2.h,
        margin: EdgeInsets.only(bottom: 14.h, left: 4.w, right: 4.w),
        color: active ? color : AppColor.cardBorder,
      ),
    );
  }

  Color _stageColor(ApplicationStage stage) {
    return switch (stage) {
      ApplicationStage.applied => AppColor.primary,
      ApplicationStage.reviewing => AppColor.info,
      ApplicationStage.shortlisted => AppColor.needsImprovement,
      ApplicationStage.interview => AppColor.info,
      ApplicationStage.offer => AppColor.mastered,
      ApplicationStage.rejected => AppColor.missing,
    };
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 48.h),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 46.r, color: AppColor.textMuted),
          10.verticalSpace,
          Text(
            title,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textPrimary,
            ),
          ),
          6.verticalSpace,
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColor.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _EnhancedJobCard extends StatelessWidget {
  final JobMatchModel job;
  final bool isSaved;
  final JobApplicationRecord? existingApplication;
  final CareerTrackThemePalette palette;
  final VoidCallback onToggleSave;
  final VoidCallback onApply;

  const _EnhancedJobCard({
    required this.job,
    required this.isSaved,
    required this.existingApplication,
    required this.palette,
    required this.onToggleSave,
    required this.onApply,
  });

  @override
  Widget build(BuildContext context) {
    final scoreColor = job.matchPercentage >= 85
        ? AppColor.mastered
        : (job.matchPercentage >= 70 ? palette.primary : AppColor.warning);

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: existingApplication != null
              ? AppColor.mastered.withValues(alpha: 0.45)
              : AppColor.cardBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Compatibility Score Ring
              Container(
                width: 50.r,
                height: 50.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scoreColor.withValues(alpha: 0.12),
                  border: Border.all(color: scoreColor, width: 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${job.matchPercentage}%',
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w900,
                        color: scoreColor,
                      ),
                    ),
                    Text(
                      'MATCH',
                      style: TextStyle(
                        fontSize: 7.sp,
                        fontWeight: FontWeight.w800,
                        color: scoreColor,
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
                      job.title,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    3.verticalSpace,
                    Text(
                      '${job.company} • ${job.location} (${job.workMode})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AppColor.textSecondary,
                      ),
                    ),
                    6.verticalSpace,
                    Wrap(
                      spacing: 6.w,
                      runSpacing: 4.h,
                      children: [
                        _metaTag(job.type, palette.primarySubtle, palette.primary),
                        _metaTag(
                          job.salaryRange,
                          AppColor.accentLight,
                          AppColor.accentSecondary,
                        ),
                        if (job.isPostedByRecruiter)
                          _metaTag(
                            'Verified Recruiter',
                            AppColor.infoLight,
                            AppColor.info,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleSave,
                icon: Icon(
                  isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: isSaved ? palette.primary : AppColor.textMuted,
                  size: 22.r,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          12.verticalSpace,
          Text(
            job.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColor.textSecondary,
              height: 1.4,
            ),
          ),
          10.verticalSpace,
          // Transparent Skill Coverage
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: [
              ...job.matchingSkills.map(
                (s) => _skillPill(s, matched: true),
              ),
              ...job.missingSkills.map(
                (s) => _skillPill(s, matched: false),
              ),
            ],
          ),
          10.verticalSpace,
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: AppColor.surfaceLight,
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 14.r,
                  color: palette.primary,
                ),
                7.horizontalSpace,
                Expanded(
                  child: Text(
                    job.aiMatchingNote,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AppColor.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          12.verticalSpace,
          Row(
            children: [
              Expanded(
                child: existingApplication != null
                    ? LearnovaOutlinedButton(
                        id: 'applied_status_${job.id}',
                        label: 'Status: ${existingApplication!.stage.label}',
                        leadingIcon: Icons.check_circle_rounded,
                        onPressed: null,
                      )
                    : LearnovaPrimaryButton(
                        id: 'apply_job_${job.id}',
                        label: 'Apply with AI Match',
                        backgroundColor: palette.primary,
                        leadingIcon: Icons.send_rounded,
                        onPressed: onApply,
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaTag(String text, Color bg, Color fg) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7.r),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.sp,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _skillPill(String skill, {required bool matched}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: matched ? AppColor.masteredLight : AppColor.missingLight,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            matched ? Icons.check_rounded : Icons.add_circle_outline_rounded,
            size: 11.r,
            color: matched ? AppColor.mastered : AppColor.missing,
          ),
          3.horizontalSpace,
          Text(
            skill,
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: matched ? AppColor.mastered : AppColor.missing,
            ),
          ),
        ],
      ),
    );
  }
}
