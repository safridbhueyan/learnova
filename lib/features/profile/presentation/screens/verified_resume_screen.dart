import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:printing/printing.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/marksheet/provider/marksheet_provider.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../../coding_lab/application/code_lab_provider.dart';
import '../../../learning/application/skill_roadmap_lock_provider.dart';
import '../../application/verified_resume_pdf_service.dart';

class _CvStudioState {
  final int activeTab; // 0: Auto Verified PDF, 1: Manual CV Builder, 2: Custom PDF Preview
  final VerifiedResumeData? customData;

  const _CvStudioState({this.activeTab = 0, this.customData});

  _CvStudioState copyWith({
    int? activeTab,
    VerifiedResumeData? customData,
  }) => _CvStudioState(
    activeTab: activeTab ?? this.activeTab,
    customData: customData ?? this.customData,
  );
}

class _CvStudioNotifier extends AutoDisposeNotifier<_CvStudioState> {
  @override
  _CvStudioState build() => const _CvStudioState();

  void setTab(int idx) => state = state.copyWith(activeTab: idx.clamp(0, 2));

  void previewManualCv(VerifiedResumeData data) {
    state = state.copyWith(activeTab: 2, customData: data);
  }
}

final _cvStudioProvider =
    AutoDisposeNotifierProvider<_CvStudioNotifier, _CvStudioState>(
      _CvStudioNotifier.new,
    );

class VerifiedResumeScreen extends ConsumerStatefulWidget {
  const VerifiedResumeScreen({super.key});

  @override
  ConsumerState<VerifiedResumeScreen> createState() =>
      _VerifiedResumeScreenState();
}

class _VerifiedResumeScreenState extends ConsumerState<VerifiedResumeScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _portfolioCtrl;
  late final TextEditingController _summaryCtrl;
  late final TextEditingController _universityCtrl;
  late final TextEditingController _deptCtrl;
  late final TextEditingController _semesterCtrl;
  late final TextEditingController _cgpaCtrl;
  late final TextEditingController _skillsCtrl;
  late final TextEditingController _experienceCtrl;
  late final TextEditingController _projectsCtrl;
  late final TextEditingController _certsCtrl;

  @override
  void initState() {
    super.initState();
    final student = ref.read(studentProfileProvider);
    final marksheet = ref.read(marksheetProvider);
    final liveCgpa = marksheet.cumulativeCGPA > 0
        ? marksheet.cumulativeCGPA.toStringAsFixed(2)
        : student.cgpa;

    _nameCtrl = TextEditingController(text: student.name);
    _roleCtrl = TextEditingController(text: student.targetCareer);
    _emailCtrl = TextEditingController(text: student.email);
    _phoneCtrl = TextEditingController(text: '+880 17XX-XXXXXX');
    _locationCtrl = TextEditingController(text: 'Dhaka, Bangladesh');
    _portfolioCtrl = TextEditingController(text: 'https://github.com/');
    _summaryCtrl = TextEditingController(
      text:
          'Motivated ${student.department} student at ${student.university} specializing in ${student.targetCareer} with strong foundations in software architecture and problem solving.',
    );
    _universityCtrl = TextEditingController(text: student.university);
    _deptCtrl = TextEditingController(text: student.department);
    _semesterCtrl = TextEditingController(text: marksheet.selectedSemester);
    _cgpaCtrl = TextEditingController(text: liveCgpa);
    _skillsCtrl = TextEditingController(
      text: student.skills.map((s) => s.name).join(', '),
    );
    _experienceCtrl = TextEditingController(
      text: 'Undergraduate Teaching Assistant — Assisted students with lab projects\nFreelance Developer — Built responsive mobile & web prototypes',
    );
    _projectsCtrl = TextEditingController(
      text: student.projects
          .map((p) => '${p.title} :: ${p.description}')
          .join('\n'),
    );
    _certsCtrl = TextEditingController(
      text: 'Learnova Verified ${student.targetCareer} Track',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _locationCtrl.dispose();
    _portfolioCtrl.dispose();
    _summaryCtrl.dispose();
    _universityCtrl.dispose();
    _deptCtrl.dispose();
    _semesterCtrl.dispose();
    _cgpaCtrl.dispose();
    _skillsCtrl.dispose();
    _experienceCtrl.dispose();
    _projectsCtrl.dispose();
    _certsCtrl.dispose();
    super.dispose();
  }

  VerifiedResumeData _buildManualData() {
    final skills = _skillsCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final exp = _experienceCtrl.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final certs = _certsCtrl.text
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final projects = _projectsCtrl.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) {
          final parts = line.split('::');
          if (parts.length >= 2) {
            return (title: parts.first.trim(), description: parts.sublist(1).join('::').trim());
          }
          return (title: line, description: '');
        })
        .toList();

    return VerifiedResumeData(
      fullName: _nameCtrl.text.trim().isEmpty ? 'Student' : _nameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      location: _locationCtrl.text.trim(),
      portfolioUrl: _portfolioCtrl.text.trim(),
      summary: _summaryCtrl.text.trim(),
      university: _universityCtrl.text.trim(),
      department: _deptCtrl.text.trim(),
      semester: _semesterCtrl.text.trim(),
      targetCareer: _roleCtrl.text.trim(),
      cgpa: _cgpaCtrl.text.trim(),
      completedCredits: 0,
      roadmapCompleted: 0,
      roadmapTotal: 0,
      codeLabXp: 0,
      skills: skills,
      topCourses: const [],
      experience: exp,
      certifications: certs,
      projects: projects,
      isManualCustom: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(studentProfileProvider);
    final marksheet = ref.watch(marksheetProvider);
    final roadmap = ref.watch(skillRoadmapLockProvider);
    final codeLab = ref.watch(codeLabProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final studio = ref.watch(_cvStudioProvider);

    final liveCgpa = marksheet.cumulativeCGPA > 0
        ? marksheet.cumulativeCGPA.toStringAsFixed(2)
        : student.cgpa;

    final topCourses = marksheet.semesterCourses.values
        .expand((list) => list)
        .map((c) => '${c.courseTitle} (${c.letterGrade})')
        .toList();

    final autoResumeData = VerifiedResumeData(
      fullName: student.name,
      email: student.email,
      university: student.university,
      department: student.department,
      semester: marksheet.selectedSemester,
      targetCareer: student.targetCareer,
      cgpa: liveCgpa,
      completedCredits: marksheet.totalCompletedCredits,
      roadmapCompleted: roadmap.completedCount,
      roadmapTotal: roadmap.nodes.length,
      codeLabXp: codeLab.totalXp,
      skills: student.skills.map((s) => s.name).toList(),
      topCourses: topCourses,
      projects: student.projects
          .map((p) => (title: p.title, description: p.description))
          .toList(),
    );

    final activePdfData = studio.activeTab == 2 && studio.customData != null
        ? studio.customData!
        : autoResumeData;

    final fileName =
        '${activePdfData.fullName.replaceAll(RegExp(r'\s+'), '_')}_Learnova_CV.pdf';

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('CV & Resume Studio'),
        actions: [
          if (studio.activeTab != 1)
            IconButton(
              tooltip: 'Share PDF',
              icon: const Icon(Icons.share_rounded),
              onPressed: () async {
                final bytes = await VerifiedResumePdfService.buildResumePdf(
                  activePdfData,
                );
                await Printing.sharePdf(bytes: bytes, filename: fileName);
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
            child: Container(
              padding: EdgeInsets.all(4.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Row(
                children: [
                  _segTab(
                    label: 'Auto Verified CV',
                    selected: studio.activeTab == 0,
                    color: palette.primary,
                    onTap: () => ref.read(_cvStudioProvider.notifier).setTab(0),
                  ),
                  _segTab(
                    label: 'Manual CV Builder',
                    selected: studio.activeTab == 1 || studio.activeTab == 2,
                    color: palette.primary,
                    onTap: () => ref.read(_cvStudioProvider.notifier).setTab(1),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: studio.activeTab == 1
                ? _buildManualForm(palette)
                : PdfPreview(
                    key: ValueKey('${studio.activeTab}_${activePdfData.fullName}_${activePdfData.summary}'),
                    build: (_) =>
                        VerifiedResumePdfService.buildResumePdf(activePdfData),
                    pdfFileName: fileName,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    canDebug: false,
                    allowPrinting: true,
                    allowSharing: true,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _segTab({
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
          padding: EdgeInsets.symmetric(vertical: 10.h),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(11.r),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColor.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManualForm(CareerTrackThemePalette palette) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customize every section of your CV manually and export an ATS-ready PDF with QR code.',
            style: TextStyle(fontSize: 12.sp, color: AppColor.textSecondary),
          ),
          14.verticalSpace,
          _field('Full Name', _nameCtrl),
          _field('Target Role / Headline', _roleCtrl),
          Row(
            children: [
              Expanded(child: _field('Email', _emailCtrl)),
              10.horizontalSpace,
              Expanded(child: _field('Phone', _phoneCtrl)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field('Location', _locationCtrl)),
              10.horizontalSpace,
              Expanded(child: _field('Portfolio / GitHub URL', _portfolioCtrl)),
            ],
          ),
          _field('Professional Summary', _summaryCtrl, maxLines: 3),
          Row(
            children: [
              Expanded(child: _field('University', _universityCtrl)),
              10.horizontalSpace,
              Expanded(child: _field('Department / Degree', _deptCtrl)),
            ],
          ),
          Row(
            children: [
              Expanded(child: _field('Semester / Grad Year', _semesterCtrl)),
              10.horizontalSpace,
              Expanded(child: _field('CGPA', _cgpaCtrl)),
            ],
          ),
          _field(
            'Skills (comma-separated)',
            _skillsCtrl,
            maxLines: 2,
          ),
          _field(
            'Experience / Internships (one per line)',
            _experienceCtrl,
            maxLines: 3,
          ),
          _field(
            'Projects (format: Title :: Description, one per line)',
            _projectsCtrl,
            maxLines: 4,
          ),
          _field(
            'Certifications & Awards (one per line)',
            _certsCtrl,
            maxLines: 2,
          ),
          14.verticalSpace,
          LearnovaPrimaryButton(
            id: 'generate_manual_cv_pdf_btn',
            label: 'Generate & Preview Custom CV PDF',
            backgroundColor: palette.primary,
            leadingIcon: Icons.picture_as_pdf_rounded,
            onPressed: () {
              final custom = _buildManualData();
              ref.read(_cvStudioProvider.notifier).previewManualCv(custom);
            },
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: AppColor.textPrimary,
            ),
          ),
          5.verticalSpace,
          TextField(
            controller: controller,
            maxLines: maxLines,
            style: TextStyle(fontSize: 12.5.sp, color: AppColor.textPrimary),
          ),
        ],
      ),
    );
  }
}
