import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../core/utils/grading_scale.dart';
import '../../../../core/models/semester_marksheet_model.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../provider/marksheet_provider.dart';

final _dialogGradeLetterProvider =
    NotifierProvider.autoDispose<_DialogGradeNotifier, String>(
      _DialogGradeNotifier.new,
    );

class _DialogGradeNotifier extends AutoDisposeNotifier<String> {
  @override
  String build() => 'A+';

  void setLetter(String value) => state = value;
}

class AddSemesterMarksDialog extends ConsumerStatefulWidget {
  const AddSemesterMarksDialog({super.key});

  @override
  ConsumerState<AddSemesterMarksDialog> createState() =>
      _AddSemesterMarksDialogState();
}

class _AddSemesterMarksDialogState
    extends ConsumerState<AddSemesterMarksDialog> {
  late final TextEditingController _codeController;
  late final TextEditingController _titleController;
  late final TextEditingController _creditController;
  late final TextEditingController _midtermController;
  late final TextEditingController _finalController;
  late final TextEditingController _quizController;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController();
    _titleController = TextEditingController();
    _creditController = TextEditingController(text: '3');
    _midtermController = TextEditingController(text: '25');
    _finalController = TextEditingController(text: '42');
    _quizController = TextEditingController(text: '18');
  }

  @override
  void dispose() {
    _codeController.dispose();
    _titleController.dispose();
    _creditController.dispose();
    _midtermController.dispose();
    _finalController.dispose();
    _quizController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final marksheetState = ref.watch(marksheetProvider);
    final selectedLetter = ref.watch(_dialogGradeLetterProvider);
    const scale = GradingScale.ugcStandard4;

    return Dialog(
      child: Padding(
        padding: EdgeInsets.all(20.r),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Add Course Mark',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 9.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.primarySubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      marksheetState.selectedSemester,
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.primary,
                      ),
                    ),
                  ),
                ],
              ),
              14.verticalSpace,
              TextField(
                controller: _codeController,
                decoration: const InputDecoration(
                  labelText: 'Course Code (e.g. CSE-301)',
                ),
              ),
              10.verticalSpace,
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Course Title',
                ),
              ),
              10.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _creditController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Credits (1–6)',
                      ),
                    ),
                  ),
                  10.horizontalSpace,
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: selectedLetter,
                      decoration: const InputDecoration(labelText: 'Grade'),
                      items: scale.bands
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
                              .read(_dialogGradeLetterProvider.notifier)
                              .setLetter(val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              10.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _midtermController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Mid (30)'),
                    ),
                  ),
                  8.horizontalSpace,
                  Expanded(
                    child: TextField(
                      controller: _finalController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Final (50)',
                      ),
                    ),
                  ),
                  8.horizontalSpace,
                  Expanded(
                    child: TextField(
                      controller: _quizController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Quiz (20)'),
                    ),
                  ),
                ],
              ),
              18.verticalSpace,
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  8.horizontalSpace,
                  ElevatedButton(
                    onPressed: () {
                      final code = _codeController.text.trim().isEmpty
                          ? 'CSE-101'
                          : _codeController.text.trim().toUpperCase();
                      final title = _titleController.text.trim().isEmpty
                          ? 'Computer Science Course'
                          : _titleController.text.trim();
                      final credits =
                          (int.tryParse(_creditController.text.trim()) ?? 3)
                              .clamp(1, 6);
                      final mid =
                          (double.tryParse(_midtermController.text.trim()) ??
                                  25.0)
                              .clamp(0.0, 30.0);
                      final fn =
                          (double.tryParse(_finalController.text.trim()) ??
                                  42.0)
                              .clamp(0.0, 50.0);
                      final qz =
                          (double.tryParse(_quizController.text.trim()) ?? 18.0)
                              .clamp(0.0, 20.0);
                      final band =
                          scale.findByLetter(selectedLetter) ??
                          scale.bands.first;

                      final newCourse = CourseMark(
                        courseCode: code,
                        courseTitle: title,
                        creditHours: credits,
                        midtermMarks: mid,
                        finalMarks: fn,
                        quizAssignmentMarks: qz,
                        totalMarks: mid + fn + qz,
                        letterGrade: band.letter,
                        gradePoint: band.gradePoint,
                      );

                      ref.read(marksheetProvider.notifier).addCourseMark(
                            marksheetState.selectedSemester,
                            newCourse,
                          );
                      Navigator.of(context).pop();
                    },
                    child: const Text('Save Course'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
