import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/grading_scale.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/features/screens/marksheet/provider/marksheet_provider.dart';
import '../../data/repositories/academic_ocr_repository.dart';
import '../../data/services/transcript_text_parser.dart';
import '../../domain/entities/ocr_result_models.dart';
import 'post_scan_skill_reveal_screen.dart';

class _OcrReviewSessionState {
  final OcrTranscriptExtraction extraction;
  final GradingScale activeScale;
  final bool replaceExistingSemester;
  final bool showRawText;
  final bool isSaving;
  final String? errorMessage;

  const _OcrReviewSessionState({
    required this.extraction,
    required this.activeScale,
    this.replaceExistingSemester = false,
    this.showRawText = false,
    this.isSaving = false,
    this.errorMessage,
  });

  _OcrReviewSessionState copyWith({
    OcrTranscriptExtraction? extraction,
    GradingScale? activeScale,
    bool? replaceExistingSemester,
    bool? showRawText,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return _OcrReviewSessionState(
      extraction: extraction ?? this.extraction,
      activeScale: activeScale ?? this.activeScale,
      replaceExistingSemester:
          replaceExistingSemester ?? this.replaceExistingSemester,
      showRawText: showRawText ?? this.showRawText,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final _ocrReviewProvider = NotifierProvider.autoDispose
    .family<_OcrReviewNotifier, _OcrReviewSessionState, OcrTranscriptExtraction>(
      _OcrReviewNotifier.new,
    );

class _OcrReviewNotifier
    extends
        AutoDisposeFamilyNotifier<
          _OcrReviewSessionState,
          OcrTranscriptExtraction
        > {
  @override
  _OcrReviewSessionState build(OcrTranscriptExtraction arg) {
    final initialScale = GradingScale.presets.firstWhere(
      (s) => s.id == arg.gradingScaleId,
      orElse: () => GradingScale.ugcStandard4,
    );
    return _OcrReviewSessionState(
      extraction: arg,
      activeScale: initialScale,
      showRawText: arg.courses.isEmpty,
    );
  }

  void setSemesterSlot(String slot) {
    state = state.copyWith(
      extraction: state.extraction.copyWith(mappedSemesterSlot: slot),
      clearError: true,
    );
  }

  void setGradingScale(GradingScale newScale) {
    final remapped = state.extraction.courses.map((course) {
      final band =
          newScale.findByLetter(course.letterGrade) ??
          (course.marksObtained != null
              ? newScale.findByMarks(course.marksObtained!)
              : newScale.bands.first);
      return course.copyWith(
        letterGrade: band?.letter ?? course.letterGrade,
        gradePoint: band?.gradePoint ?? course.gradePoint,
      );
    }).toList();

    state = state.copyWith(
      activeScale: newScale,
      extraction: state.extraction.copyWith(
        gradingScaleId: newScale.id,
        courses: remapped,
      ),
      clearError: true,
    );
  }

  void setReplaceExisting(bool replace) {
    state = state.copyWith(replaceExistingSemester: replace);
  }

  void toggleRawText() {
    state = state.copyWith(showRawText: !state.showRawText);
  }

  void upsertCourse(ExtractedCourseDraft updated) {
    final list = [...state.extraction.courses];
    final idx = list.indexWhere((c) => c.id == updated.id);
    if (idx >= 0) {
      list[idx] = updated;
    } else {
      list.add(updated);
    }
    state = state.copyWith(
      extraction: state.extraction.copyWith(courses: list),
      clearError: true,
    );
  }

  void deleteCourse(String id) {
    final list = state.extraction.courses.where((c) => c.id != id).toList();
    state = state.copyWith(
      extraction: state.extraction.copyWith(courses: list),
    );
  }

  void setSaving(bool saving) {
    state = state.copyWith(isSaving: saving, clearError: saving);
  }

  void setError(String message) {
    state = state.copyWith(isSaving: false, errorMessage: message);
  }
}

class OcrVerificationScreen extends ConsumerWidget {
  final OcrTranscriptExtraction initialExtraction;

  const OcrVerificationScreen({
    super.key,
    required this.initialExtraction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewState = ref.watch(_ocrReviewProvider(initialExtraction));
    final extraction = reviewState.extraction;
    final scale = reviewState.activeScale;
    final marksheetState = ref.watch(marksheetProvider);
    final hasDuplicateSemester = marksheetState.hasCoursesForSemester(
      extraction.mappedSemesterSlot,
    );
    final sgpa = extraction.calculateVerifiedGpa(scale);
    final confidencePct = (extraction.overallConfidence * 100).round();

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: const Text('Verify Extracted Marks'),
        actions: [
          TextButton.icon(
            onPressed: () {
              _showCourseEditSheet(
                context: context,
                ref: ref,
                scale: scale,
                existing: null,
              );
            },
            icon: Icon(
              Icons.add_rounded,
              size: 18.sp,
              color: AppColor.primary,
            ),
            label: Text(
              'Add Course',
              style: TextStyle(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w700,
                color: AppColor.primary,
              ),
            ),
          ),
          8.horizontalSpace,
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 24.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildOverviewCard(
                    context: context,
                    ref: ref,
                    reviewState: reviewState,
                    confidencePct: confidencePct,
                  ),
                  14.verticalSpace,
                  _buildConfigurationCard(
                    ref: ref,
                    reviewState: reviewState,
                    hasDuplicateSemester: hasDuplicateSemester,
                  ),
                  if (reviewState.errorMessage != null) ...[
                    12.verticalSpace,
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12.r),
                      decoration: BoxDecoration(
                        color: AppColor.missingLight,
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                      child: Text(
                        reviewState.errorMessage!,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColor.missing,
                        ),
                      ),
                    ),
                  ],
                  18.verticalSpace,
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Detected Courses (${extraction.courses.length})',
                        style: TextStyle(
                          fontSize: 15.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      if (extraction.uncertainCourseCount > 0)
                        LearnovaBadgePill(
                          label:
                              '${extraction.uncertainCourseCount} Needs Review',
                          foregroundColor: AppColor.warning,
                          backgroundColor: AppColor.warningLight,
                          icon: Icons.warning_amber_rounded,
                        ),
                    ],
                  ),
                  10.verticalSpace,
                  if (extraction.courses.isEmpty)
                    _buildEmptyDetectionCard(context, ref, scale)
                  else
                    ...extraction.courses.map((course) {
                      return _buildCourseReviewCard(
                        context: context,
                        ref: ref,
                        course: course,
                        scale: scale,
                      );
                    }),
                ],
              ),
            ),
          ),
          _buildBottomCommitBar(
            context: context,
            ref: ref,
            reviewState: reviewState,
            sgpa: sgpa,
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCard({
    required BuildContext context,
    required WidgetRef ref,
    required _OcrReviewSessionState reviewState,
    required int confidencePct,
  }) {
    final extraction = reviewState.extraction;
    final previewPath = extraction.croppedImagePath ?? extraction.originalFilePath;
    final hasImagePreview =
        extraction.mimeType != 'application/pdf' &&
        File(previewPath).existsSync();

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        gradient: AppColor.heroGradient,
        borderRadius: BorderRadius.circular(22.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (hasImagePreview)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12.r),
                  child: Image.file(
                    File(previewPath),
                    width: 56.r,
                    height: 56.r,
                    fit: BoxFit.cover,
                  ),
                )
              else
                Container(
                  width: 52.r,
                  height: 52.r,
                  decoration: BoxDecoration(
                    color: AppColor.textOnPrimary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                  child: Icon(
                    extraction.mimeType == 'application/pdf'
                        ? Icons.picture_as_pdf_rounded
                        : Icons.document_scanner_rounded,
                    color: AppColor.accent,
                    size: 26.sp,
                  ),
                ),
              12.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        LearnovaBadgePill(
                          label: extraction.courses.isEmpty
                              ? 'Manual Review'
                              : '$confidencePct% OCR Confidence',
                          foregroundColor: confidencePct >= 78
                              ? AppColor.accent
                              : AppColor.needsImprovement,
                          backgroundColor: AppColor.textOnPrimary.withValues(
                            alpha: 0.12,
                          ),
                          icon: Icons.auto_awesome_rounded,
                        ),
                      ],
                    ),
                    6.verticalSpace,
                    Text(
                      extraction.detectedUniversity ??
                          'Academic Transcript Scan',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textOnPrimary,
                      ),
                    ),
                    if (extraction.detectedSemesterLabel != null)
                      Text(
                        'Detected Term: ${extraction.detectedSemesterLabel}',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: AppColor.textOnPrimary.withValues(alpha: 0.75),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          12.verticalSpace,
          InkWell(
            onTap: () => ref
                .read(_ocrReviewProvider(initialExtraction).notifier)
                .toggleRawText(),
            borderRadius: BorderRadius.circular(10.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 4.h),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    reviewState.showRawText
                        ? Icons.expand_less_rounded
                        : Icons.subject_rounded,
                    color: AppColor.accent,
                    size: 16.sp,
                  ),
                  6.horizontalSpace,
                  Text(
                    reviewState.showRawText
                        ? 'Hide Raw Extracted OCR Text'
                        : 'Inspect Raw Extracted OCR Text',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: AppColor.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (reviewState.showRawText) ...[
            8.verticalSpace,
            Container(
              width: double.infinity,
              constraints: BoxConstraints(maxHeight: 130.h),
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: SingleChildScrollView(
                child: Text(
                  extraction.rawText.trim().isEmpty
                      ? 'No machine-readable text was detected in the selected region. Adjust the crop frame over the marks table or add course rows below.'
                      : extraction.rawText,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontFamily: 'monospace',
                    color: AppColor.textOnPrimary.withValues(alpha: 0.88),
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildConfigurationCard({
    required WidgetRef ref,
    required _OcrReviewSessionState reviewState,
    required bool hasDuplicateSemester,
  }) {
    final notifier = ref.read(_ocrReviewProvider(initialExtraction).notifier);

    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Semester & University Grading Scale',
            style: TextStyle(
              fontSize: 13.5.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textPrimary,
            ),
          ),
          12.verticalSpace,
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: reviewState.extraction.mappedSemesterSlot,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Target Semester',
                  ),
                  items: TranscriptTextParser.canonicalSemesterSlots
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(
                            s,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.5.sp),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (val) {
                    if (val != null) notifier.setSemesterSlot(val);
                  },
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: reviewState.activeScale.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Grading Scale',
                  ),
                  items: GradingScale.presets
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            s.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.sp),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (id) {
                    if (id == null) return;
                    final nextScale = GradingScale.presets.firstWhere(
                      (s) => s.id == id,
                    );
                    notifier.setGradingScale(nextScale);
                  },
                ),
              ),
            ],
          ),
          if (hasDuplicateSemester) ...[
            12.verticalSpace,
            Container(
              padding: EdgeInsets.all(12.r),
              decoration: BoxDecoration(
                color: AppColor.warningLight,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.copy_all_rounded,
                        size: 16.sp,
                        color: AppColor.warning,
                      ),
                      6.horizontalSpace,
                      Expanded(
                        child: Text(
                          '${reviewState.extraction.mappedSemesterSlot} already has recorded courses',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColor.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  8.verticalSpace,
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Merge / Update'),
                          selected: !reviewState.replaceExistingSemester,
                          onSelected: (_) =>
                              notifier.setReplaceExisting(false),
                        ),
                      ),
                      8.horizontalSpace,
                      Expanded(
                        child: ChoiceChip(
                          label: const Text('Replace All'),
                          selected: reviewState.replaceExistingSemester,
                          onSelected: (_) => notifier.setReplaceExisting(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyDetectionCard(
    BuildContext context,
    WidgetRef ref,
    GradingScale scale,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(22.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: AppColor.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(14.r),
            decoration: const BoxDecoration(
              color: AppColor.primarySubtle,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.find_in_page_outlined,
              size: 30.sp,
              color: AppColor.primary,
            ),
          ),
          12.verticalSpace,
          Text(
            'No Structured Course Rows Auto-Detected',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textPrimary,
            ),
          ),
          6.verticalSpace,
          Text(
            'Learnova never inserts fake grades when an image has no clear marksheet rows. Re-crop tightly around the course table or tap below to enter courses manually.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColor.textSecondary,
              height: 1.45,
            ),
          ),
          16.verticalSpace,
          LearnovaOutlinedButton(
            id: 'ocr_empty_add_course_btn',
            label: 'Add Course Row Manually',
            leadingIcon: Icons.add_rounded,
            onPressed: () {
              _showCourseEditSheet(
                context: context,
                ref: ref,
                scale: scale,
                existing: null,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCourseReviewCard({
    required BuildContext context,
    required WidgetRef ref,
    required ExtractedCourseDraft course,
    required GradingScale scale,
  }) {
    final flagged = course.needsReview;

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: flagged
              ? AppColor.needsImprovement.withValues(alpha: 0.7)
              : AppColor.cardBorder,
          width: flagged ? 1.4 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColor.primarySubtle,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  course.courseCode,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.primary,
                  ),
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.courseTitle,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    4.verticalSpace,
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 4.h,
                      children: [
                        Text(
                          '${course.credits} Credits',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: AppColor.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (course.marksObtained != null)
                          Text(
                            '• ${course.marksObtained!.toStringAsFixed(1)} Marks',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: AppColor.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                decoration: BoxDecoration(
                  color: AppColor.accentLight,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Column(
                  children: [
                    Text(
                      course.letterGrade,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w900,
                        color: AppColor.accentSecondary,
                      ),
                    ),
                    Text(
                      course.gradePoint.toStringAsFixed(2),
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.accentSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          10.verticalSpace,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: LearnovaBadgePill(
                  label: flagged
                      ? 'Check: ${course.uncertainFields.join(', ')}'
                      : (course.isManuallyEdited
                            ? 'Human Verified'
                            : '${(course.confidence * 100).round()}% Confidence'),
                  foregroundColor: flagged
                      ? AppColor.warning
                      : AppColor.mastered,
                  backgroundColor: flagged
                      ? AppColor.warningLight
                      : AppColor.masteredLight,
                  icon: flagged
                      ? Icons.edit_note_rounded
                      : Icons.verified_rounded,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Edit Course',
                    onPressed: () {
                      _showCourseEditSheet(
                        context: context,
                        ref: ref,
                        scale: scale,
                        existing: course,
                      );
                    },
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 18.sp,
                      color: AppColor.primary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove Row',
                    onPressed: () {
                      ref
                          .read(_ocrReviewProvider(initialExtraction).notifier)
                          .deleteCourse(course.id);
                    },
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 18.sp,
                      color: AppColor.missing,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomCommitBar({
    required BuildContext context,
    required WidgetRef ref,
    required _OcrReviewSessionState reviewState,
    required double sgpa,
  }) {
    final extraction = reviewState.extraction;
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
      decoration: const BoxDecoration(
        color: AppColor.surface,
        border: Border(top: BorderSide(color: AppColor.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${extraction.mappedSemesterSlot} • ${extraction.totalCredits.toStringAsFixed(1)} Credits',
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColor.textSecondary,
                  ),
                ),
                Text(
                  'Calculated SGPA: ${sgpa.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w900,
                    color: AppColor.primary,
                  ),
                ),
              ],
            ),
            12.verticalSpace,
            LearnovaPrimaryButton(
              id: 'confirm_verified_ocr_btn',
              label: 'Confirm & Save Verified Results',
              leadingIcon: Icons.check_circle_outline_rounded,
              isLoading: reviewState.isSaving,
              onPressed: () async {
                final notifier = ref.read(
                  _ocrReviewProvider(initialExtraction).notifier,
                );
                notifier.setSaving(true);

                final result = await ref
                    .read(academicOcrRepositoryProvider)
                    .saveVerifiedExtraction(
                      extraction: reviewState.extraction,
                      scale: reviewState.activeScale,
                      replaceExistingSemester:
                          reviewState.replaceExistingSemester,
                    );

                if (!context.mounted) return;
                result.when(
                  success: (_) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => PostScanSkillRevealScreen(
                          savedCourseCount:
                              reviewState.extraction.courses.length,
                          semesterGpa: sgpa,
                          semesterLabel:
                              reviewState.extraction.mappedSemesterSlot,
                        ),
                      ),
                    );
                  },
                  failure: (err) => notifier.setError(err.message),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showCourseEditSheet({
    required BuildContext context,
    required WidgetRef ref,
    required GradingScale scale,
    required ExtractedCourseDraft? existing,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (_) => _CourseRowEditSheet(
        scale: scale,
        existing: existing,
        onSave: (draft) {
          ref
              .read(_ocrReviewProvider(initialExtraction).notifier)
              .upsertCourse(draft);
        },
      ),
    );
  }
}

class _CourseRowEditSheet extends ConsumerStatefulWidget {
  final GradingScale scale;
  final ExtractedCourseDraft? existing;
  final ValueChanged<ExtractedCourseDraft> onSave;

  const _CourseRowEditSheet({
    required this.scale,
    required this.existing,
    required this.onSave,
  });

  @override
  ConsumerState<_CourseRowEditSheet> createState() =>
      _CourseRowEditSheetState();
}

final _editGradeLetterProvider = NotifierProvider.autoDispose
    .family<_EditGradeLetterNotifier, String, String>(
      _EditGradeLetterNotifier.new,
    );

class _EditGradeLetterNotifier extends AutoDisposeFamilyNotifier<String, String> {
  @override
  String build(String arg) => arg;

  void setGrade(String letter) => state = letter;
}

class _CourseRowEditSheetState extends ConsumerState<_CourseRowEditSheet> {
  late final TextEditingController _codeController;
  late final TextEditingController _titleController;
  late final TextEditingController _creditsController;
  late final TextEditingController _marksController;
  late final String _initialGrade;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _codeController = TextEditingController(text: e?.courseCode ?? 'CSE-301');
    _titleController = TextEditingController(text: e?.courseTitle ?? '');
    _creditsController = TextEditingController(
      text: (e?.credits ?? 3.0).toString(),
    );
    _marksController = TextEditingController(
      text: e?.marksObtained?.toStringAsFixed(1) ?? '',
    );
    _initialGrade =
        widget.scale.findByLetter(e?.letterGrade ?? '')?.letter ??
        widget.scale.bands.first.letter;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _titleController.dispose();
    _creditsController.dispose();
    _marksController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedLetter = ref.watch(_editGradeLetterProvider(_initialGrade));
    final activeBand =
        widget.scale.findByLetter(selectedLetter) ?? widget.scale.bands.first;

    return Padding(
      padding: EdgeInsets.only(
        left: 20.w,
        right: 20.w,
        top: 20.h,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20.h,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.existing == null ? 'Add Course Mark' : 'Edit Extracted Course',
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textPrimary,
              ),
            ),
            16.verticalSpace,
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _codeController,
                    decoration: const InputDecoration(labelText: 'Course Code'),
                  ),
                ),
                10.horizontalSpace,
                Expanded(
                  child: TextField(
                    controller: _creditsController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Credits'),
                  ),
                ),
              ],
            ),
            12.verticalSpace,
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Course Title'),
            ),
            12.verticalSpace,
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: activeBand.letter,
                    decoration: const InputDecoration(labelText: 'Letter Grade'),
                    items: widget.scale.bands
                        .map(
                          (b) => DropdownMenuItem(
                            value: b.letter,
                            child: Text(
                              '${b.letter} (${b.gradePoint.toStringAsFixed(2)})',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        ref
                            .read(
                              _editGradeLetterProvider(_initialGrade).notifier,
                            )
                            .setGrade(val);
                      }
                    },
                  ),
                ),
                10.horizontalSpace,
                Expanded(
                  child: TextField(
                    controller: _marksController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Marks % (Optional)',
                    ),
                    onChanged: (raw) {
                      final m = double.tryParse(raw.trim());
                      if (m != null) {
                        final band = widget.scale.findByMarks(m);
                        if (band != null) {
                          ref
                              .read(
                                _editGradeLetterProvider(_initialGrade).notifier,
                              )
                              .setGrade(band.letter);
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
            18.verticalSpace,
            LearnovaPrimaryButton(
              id: 'save_edited_ocr_row_btn',
              label: 'Apply Course Details',
              onPressed: () {
                final code = _codeController.text.trim().isEmpty
                    ? 'CSE-101'
                    : _codeController.text.trim().toUpperCase();
                final title = _titleController.text.trim().isEmpty
                    ? 'Academic Course ($code)'
                    : _titleController.text.trim();
                final credits =
                    (double.tryParse(_creditsController.text.trim()) ?? 3.0)
                        .clamp(0.5, 12.0);
                final marks = double.tryParse(_marksController.text.trim());

                final updated = ExtractedCourseDraft(
                  id:
                      widget.existing?.id ??
                      'manual_${DateTime.now().microsecondsSinceEpoch}',
                  courseCode: code,
                  courseTitle: title,
                  subjectDomain: TranscriptTextParser.classifySubjectDomain(
                    code,
                    title,
                  ),
                  credits: credits,
                  letterGrade: activeBand.letter,
                  gradePoint: activeBand.gradePoint,
                  marksObtained: marks?.clamp(0.0, 100.0),
                  confidence: 1.0,
                  uncertainFields: const [],
                  isManuallyEdited: true,
                );

                widget.onSave(updated);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
