import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../../../src/features/screens/marksheet/provider/marksheet_provider.dart';
import '../../../../src/features/screens/student_profile/provider/student_profile_provider.dart';
import '../../../academic_ocr/presentation/utils/academic_scan_actions.dart';
import '../../application/study_help_provider.dart';
import 'snap_slide_tutor_screen.dart';

class _StudyTabNotifier extends AutoDisposeNotifier<int> {
  @override
  int build() => 0;

  void setTab(int idx) => state = idx.clamp(0, 2);
}

final _studyTabProvider = AutoDisposeNotifierProvider<_StudyTabNotifier, int>(
  _StudyTabNotifier.new,
);

class StudyHelpScreen extends ConsumerWidget {
  const StudyHelpScreen({super.key});

  Future<void> _showAddNoteDialog(BuildContext context, WidgetRef ref) async {
    final tagCtrl = TextEditingController(text: 'CSE220 • Data Structures');
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('New Daily Study Note'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tagCtrl,
                decoration: const InputDecoration(labelText: 'Course Tag'),
              ),
              10.verticalSpace,
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Note Title'),
              ),
              10.verticalSpace,
              TextField(
                controller: bodyCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Key Formulas / Lecture Notes',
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
            child: const Text('Save Note'),
          ),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await ref.read(studyHelpProvider.notifier).addNote(
            courseTag: tagCtrl.text,
            title: titleCtrl.text,
            content: bodyCtrl.text,
          );
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      tagCtrl.dispose();
      titleCtrl.dispose();
      bodyCtrl.dispose();
    });
  }

  Future<void> _showAskQuestionDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final courseCtrl = TextEditingController(text: 'CSE221 • Algorithms');
    final questionCtrl = TextEditingController();

    final posted = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Ask Course Study Help'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: courseCtrl,
              decoration: const InputDecoration(labelText: 'Course Code / Name'),
            ),
            10.verticalSpace,
            TextField(
              controller: questionCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Describe your doubt or topic',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Post Question'),
          ),
        ],
      ),
    );

    if (posted == true && questionCtrl.text.trim().isNotEmpty) {
      final student = ref.read(studentProfileProvider);
      ref.read(studyHelpProvider.notifier).askCourseQuestion(
            courseTag: courseCtrl.text.trim(),
            authorName: student.name,
            question: questionCtrl.text,
          );
    }

    Future<void>.delayed(const Duration(milliseconds: 450), () {
      courseCtrl.dispose();
      questionCtrl.dispose();
    });
  }

  Future<void> _showReplyDialog(
    BuildContext context,
    WidgetRef ref,
    String questionId,
  ) async {
    final replyCtrl = TextEditingController();
    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Reply with Study Help'),
        content: TextField(
          controller: replyCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Share an explanation, formula, or resource...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Post Reply'),
          ),
        ],
      ),
    );

    if (sent == true && replyCtrl.text.trim().isNotEmpty) {
      final student = ref.read(studentProfileProvider);
      ref.read(studyHelpProvider.notifier).addAnswer(
            questionId: questionId,
            authorName: student.name,
            answer: replyCtrl.text,
          );
    }
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      replyCtrl.dispose();
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeTab = ref.watch(_studyTabProvider);
    final study = ref.watch(studyHelpProvider);
    final retakes = ref.watch(ocrRetakeRecommendationsProvider);
    final marksheet = ref.watch(marksheetProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Study Help & Course Hub'),
        actions: [
          IconButton(
            tooltip: 'Snap-a-Slide AI Vision',
            icon: const Icon(Icons.camera_alt_outlined),
            onPressed: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SnapSlideTutorScreen(),
                ),
              );
            },
          ),
        ],
      ),
      floatingActionButton: activeTab == 2
          ? FloatingActionButton.extended(
              backgroundColor: palette.primary,
              foregroundColor: Colors.white,
              onPressed: () => _showAddNoteDialog(context, ref),
              icon: const Icon(Icons.note_add_rounded),
              label: const Text('Add Note'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 10.h),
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
                    label: 'OCR Retake (${retakes.length})',
                    selected: activeTab == 0,
                    color: palette.primary,
                    onTap: () => ref.read(_studyTabProvider.notifier).setTab(0),
                  ),
                  _segTab(
                    label: 'Outlines',
                    selected: activeTab == 1,
                    color: palette.primary,
                    onTap: () => ref.read(_studyTabProvider.notifier).setTab(1),
                  ),
                  _segTab(
                    label: 'Notes & Q&A',
                    selected: activeTab == 2,
                    color: palette.primary,
                    onTap: () => ref.read(_studyTabProvider.notifier).setTab(2),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: switch (activeTab) {
              0 => _buildRetakeTab(
                context,
                ref,
                retakes: retakes,
                currentCgpa: marksheet.cumulativeCGPA,
                palette: palette,
              ),
              1 => _buildOutlinesTab(
                guides: study.guides,
                palette: palette,
              ),
              _ => _buildNotesAndQaTab(
                context,
                ref,
                notes: study.notes,
                questions: study.questions,
                palette: palette,
              ),
            },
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
                color: selected ? Colors.white : AppColor.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRetakeTab(
    BuildContext context,
    WidgetRef ref, {
    required List<RetakeCourseSuggestion> retakes,
    required double currentCgpa,
    required CareerTrackThemePalette palette,
  }) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      children: [
        Container(
          padding: EdgeInsets.all(18.r),
          decoration: BoxDecoration(
            gradient: palette.heroGradient,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OCR ACADEMIC RETAKE ADVISOR',
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                  letterSpacing: 0.7,
                ),
              ),
              8.verticalSpace,
              Text(
                'Current CGPA: ${currentCgpa.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 21.sp,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              4.verticalSpace,
              Text(
                retakes.isEmpty
                    ? 'All scanned courses are ≥ 3.00 GP! Scan a new marksheet anytime to re-evaluate.'
                    : '${retakes.length} course(s) below 3.00 GP detected from your OCR transcript.',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.white.withValues(alpha: 0.82),
                ),
              ),
              12.verticalSpace,
              LearnovaPrimaryButton(
                id: 'scan_for_retake_btn',
                label: 'Scan New Marksheet (OCR)',
                backgroundColor: palette.accent,
                leadingIcon: Icons.document_scanner_rounded,
                onPressed: () => AcademicScanActions.openCameraScanner(context),
              ),
            ],
          ),
        ),
        16.verticalSpace,
        if (retakes.isEmpty)
          Container(
            padding: EdgeInsets.all(18.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.verified_rounded,
                  size: 42.r,
                  color: AppColor.mastered,
                ),
                10.verticalSpace,
                Text(
                  'No Retakes Needed Right Now!',
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
                4.verticalSpace,
                Text(
                  'Every recorded course in your transcript is performing strongly. Check Outlines & Daily Notes to stay ahead.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          )
        else
          ...retakes.map(
            (r) => Container(
              margin: EdgeInsets.only(bottom: 12.h),
              padding: EdgeInsets.all(15.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(18.r),
                border: Border.all(color: AppColor.missing.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      LearnovaBadgePill(
                        label: r.priority.toUpperCase(),
                        foregroundColor: AppColor.missing,
                        backgroundColor: AppColor.missingLight,
                      ),
                      const Spacer(),
                      Text(
                        '+${r.cgpaGain.toStringAsFixed(2)} CGPA',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w900,
                          color: AppColor.mastered,
                        ),
                      ),
                    ],
                  ),
                  8.verticalSpace,
                  Text(
                    '${r.courseCode} • ${r.courseTitle}',
                    style: TextStyle(
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  3.verticalSpace,
                  Text(
                    '${r.semester} • Current: ${r.currentGrade} (${r.currentGp.toStringAsFixed(2)} GP) • ${r.creditHours} Cr',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: AppColor.textSecondary,
                    ),
                  ),
                  8.verticalSpace,
                  Text(
                    r.advice,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColor.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOutlinesTab({
    required List<CourseStudyGuide> guides,
    required CareerTrackThemePalette palette,
  }) {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 32.h),
      itemCount: guides.length,
      itemBuilder: (context, index) {
        final g = guides[index];
        return Container(
          margin: EdgeInsets.only(bottom: 14.h),
          decoration: BoxDecoration(
            color: AppColor.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: AppColor.cardBorder),
          ),
          child: ExpansionTile(
            shape: const Border(),
            tilePadding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
            childrenPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
            leading: Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: palette.primarySubtle,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                Icons.menu_book_rounded,
                color: palette.primary,
                size: 20.r,
              ),
            ),
            title: Text(
              '${g.courseCode} • ${g.courseTitle}',
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textPrimary,
              ),
            ),
            subtitle: Text(
              g.creditLabel,
              style: TextStyle(fontSize: 11.5.sp, color: AppColor.textSecondary),
            ),
            children: [
              _guideSection('Course Outline', g.weeklyOutline, palette.primary),
              10.verticalSpace,
              _guideSection(
                'Study Materials & Sheets',
                g.studyMaterials,
                AppColor.info,
              ),
              10.verticalSpace,
              _guideSection(
                'Exam Prep Roadmap',
                g.examRoadmap,
                AppColor.mastered,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _guideSection(String title, List<String> items, Color bulletColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12.5.sp,
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        6.verticalSpace,
        ...items.map(
          (line) => Padding(
            padding: EdgeInsets.only(bottom: 5.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 6.r,
                  height: 6.r,
                  margin: EdgeInsets.only(top: 5.h, right: 8.w),
                  decoration: BoxDecoration(
                    color: bulletColor,
                    shape: BoxShape.circle,
                  ),
                ),
                Expanded(
                  child: Text(
                    line,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: AppColor.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotesAndQaTab(
    BuildContext context,
    WidgetRef ref, {
    required List<DailyStudyNote> notes,
    required List<CourseHelpQuestion> questions,
    required CareerTrackThemePalette palette,
  }) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 6.h, 18.w, 86.h),
      children: [
        Text(
          'Daily Study Notes (${notes.length})',
          style: TextStyle(
            fontSize: 15.sp,
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
          ),
        ),
        10.verticalSpace,
        ...notes.map(
          (n) => Container(
            margin: EdgeInsets.only(bottom: 10.h),
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(
                color: n.isPinned
                    ? palette.primary.withValues(alpha: 0.45)
                    : AppColor.cardBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LearnovaBadgePill(
                      label: n.courseTag,
                      foregroundColor: palette.primary,
                      backgroundColor: palette.primarySubtle,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => ref
                          .read(studyHelpProvider.notifier)
                          .togglePinNote(n.id),
                      icon: Icon(
                        n.isPinned
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                        size: 18.r,
                        color: n.isPinned ? palette.primary : AppColor.textMuted,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      onPressed: () =>
                          ref.read(studyHelpProvider.notifier).deleteNote(n.id),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18.r,
                        color: AppColor.missing,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                4.verticalSpace,
                Text(
                  n.title,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
                4.verticalSpace,
                Text(
                  n.content,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColor.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        18.verticalSpace,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Peer Course Help Q&A',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textPrimary,
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAskQuestionDialog(context, ref),
              icon: const Icon(Icons.help_outline_rounded, size: 16),
              label: const Text('Ask Doubt'),
            ),
          ],
        ),
        8.verticalSpace,
        ...questions.map(
          (q) => Container(
            margin: EdgeInsets.only(bottom: 12.h),
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LearnovaBadgePill(
                      label: q.courseTag,
                      foregroundColor: AppColor.info,
                      backgroundColor: AppColor.infoLight,
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => ref
                          .read(studyHelpProvider.notifier)
                          .upvoteQuestion(q.id),
                      child: Row(
                        children: [
                          Icon(
                            Icons.thumb_up_alt_outlined,
                            size: 14.r,
                            color: palette.primary,
                          ),
                          4.horizontalSpace,
                          Text(
                            '${q.upvotes}',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                              color: palette.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                8.verticalSpace,
                Text(
                  q.question,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                  ),
                ),
                3.verticalSpace,
                Text(
                  'Asked by ${q.authorName}',
                  style: TextStyle(fontSize: 10.5.sp, color: AppColor.textMuted),
                ),
                if (q.answers.isNotEmpty) ...[
                  8.verticalSpace,
                  ...q.answers.map(
                    (ans) => Container(
                      margin: EdgeInsets.only(bottom: 6.h),
                      padding: EdgeInsets.all(10.r),
                      decoration: BoxDecoration(
                        color: AppColor.surfaceLight,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        ans,
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColor.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ),
                ],
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _showReplyDialog(context, ref, q.id),
                    child: const Text('Reply'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
