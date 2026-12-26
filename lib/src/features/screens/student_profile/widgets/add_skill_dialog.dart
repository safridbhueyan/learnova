import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/models/student_profile_model.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../provider/student_profile_provider.dart';

class AddSkillDialog extends ConsumerStatefulWidget {
  const AddSkillDialog({super.key});

  @override
  ConsumerState<AddSkillDialog> createState() => _AddSkillDialogState();
}

class _AddSkillDialogState extends ConsumerState<AddSkillDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _proficiencyController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _categoryController = TextEditingController();
    _proficiencyController = TextEditingController(text: '70');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _proficiencyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: EdgeInsets.all(20.r),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Technical Skill',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              16.verticalSpace,
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Skill Name (e.g. Docker, PostgreSQL)',
                ),
              ),
              12.verticalSpace,
              TextField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Category (e.g. Backend, Cloud)',
                ),
              ),
              12.verticalSpace,
              TextField(
                controller: _proficiencyController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Self-Rated Proficiency % (0 – 100)',
                ),
              ),
              20.verticalSpace,
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  10.horizontalSpace,
                  ElevatedButton(
                    onPressed: () {
                      final name = _nameController.text.trim();
                      if (name.isEmpty) return;
                      final category = _categoryController.text.trim().isEmpty
                          ? 'General'
                          : _categoryController.text.trim();
                      final prof =
                          (int.tryParse(_proficiencyController.text.trim()) ??
                                  60)
                              .clamp(0, 100);
                      var status = 'Missing';
                      if (prof >= 85) {
                        status = 'Mastered';
                      } else if (prof >= 70) {
                        status = 'Strong';
                      } else if (prof >= 45) {
                        status = 'Needs Improvement';
                      }
                      ref.read(studentProfileProvider.notifier).addSkill(
                            SkillItem(
                              name: name,
                              category: category,
                              proficiency: prof,
                              status: status,
                            ),
                          );
                      Navigator.of(context).pop();
                    },
                    child: const Text('Add Skill'),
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
