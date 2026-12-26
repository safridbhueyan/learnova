import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../core/utils/grading_scale.dart';
import '../../../../core/models/subject_grade_model.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../provider/result_analyzer_provider.dart';

final _manualGradeChoiceProvider =
    NotifierProvider.autoDispose<_ManualGradeChoiceNotifier, String>(
      _ManualGradeChoiceNotifier.new,
    );

class _ManualGradeChoiceNotifier extends AutoDisposeNotifier<String> {
  @override
  String build() => 'A+';

  void select(String letter) => state = letter;
}

class ManualGradeDialog extends ConsumerStatefulWidget {
  const ManualGradeDialog({super.key});

  @override
  ConsumerState<ManualGradeDialog> createState() => _ManualGradeDialogState();
}

class _ManualGradeDialogState extends ConsumerState<ManualGradeDialog> {
  late final TextEditingController _subjectController;
  late final TextEditingController _categoryController;

  @override
  void initState() {
    super.initState();
    _subjectController = TextEditingController();
    _categoryController = TextEditingController(text: 'Software Eng');
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedLetter = ref.watch(_manualGradeChoiceProvider);
    const scale = GradingScale.ugcStandard4;

    return Dialog(
      child: Padding(
        padding: EdgeInsets.all(20.r),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Subject Result',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              16.verticalSpace,
              TextField(
                controller: _subjectController,
                decoration: const InputDecoration(
                  labelText: 'Subject Name (e.g. Data Structures)',
                ),
              ),
              12.verticalSpace,
              Row(
                children: [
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
                              .read(_manualGradeChoiceProvider.notifier)
                              .select(val);
                        }
                      },
                    ),
                  ),
                  10.horizontalSpace,
                  Expanded(
                    child: TextField(
                      controller: _categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Domain',
                      ),
                    ),
                  ),
                ],
              ),
              20.verticalSpace,
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Cancel'),
                  ),
                  8.horizontalSpace,
                  ElevatedButton(
                    onPressed: () {
                      final name = _subjectController.text.trim();
                      if (name.isEmpty) return;
                      final band =
                          scale.findByLetter(selectedLetter) ??
                          scale.bands.first;
                      final category = _categoryController.text.trim().isEmpty
                          ? 'Computer Science'
                          : _categoryController.text.trim();

                      ref
                          .read(resultAnalyzerProvider.notifier)
                          .addManualSubjectGrade(
                            SubjectGrade(
                              subjectName: name,
                              grade: band.letter,
                              gpa: band.gradePoint,
                              category: category,
                            ),
                          );
                      Navigator.of(context).pop(true);
                    },
                    child: const Text('Save Subject'),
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
