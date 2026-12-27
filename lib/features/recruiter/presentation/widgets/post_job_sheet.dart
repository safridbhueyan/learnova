import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../application/job_ecosystem_provider.dart';

class PostJobSheet extends ConsumerStatefulWidget {
  const PostJobSheet({super.key});

  static Future<bool?> open(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      builder: (_) => const PostJobSheet(),
    );
  }

  @override
  ConsumerState<PostJobSheet> createState() => _PostJobSheetState();
}

class _PostJobSheetState extends ConsumerState<PostJobSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _locationCtrl = TextEditingController(text: 'Dhaka');
  final _salaryCtrl = TextEditingController(text: '\$700 - \$1,100 / mo');
  final _deadlineCtrl = TextEditingController(text: '28 Feb 2027');
  final _skillsCtrl = TextEditingController(
    text: 'Flutter, Dart, Riverpod, REST API, Git',
  );
  final _descCtrl = TextEditingController();

  final _trackNotifier = ValueNotifier<String>('Flutter');
  final _typeNotifier = ValueNotifier<String>('Full-Time');
  final _modeNotifier = ValueNotifier<String>('Hybrid');

  static const _tracks = [
    'Flutter',
    'Backend',
    'Frontend',
    'Machine Learning',
    'Data Science',
    'UI/UX',
    'CP',
  ];
  static const _types = ['Full-Time', 'Internship', 'Part-Time', 'Contract'];
  static const _modes = ['Remote', 'Hybrid', 'On-site'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _locationCtrl.dispose();
    _salaryCtrl.dispose();
    _deadlineCtrl.dispose();
    _skillsCtrl.dispose();
    _descCtrl.dispose();
    _trackNotifier.dispose();
    _typeNotifier.dispose();
    _modeNotifier.dispose();
    super.dispose();
  }

  void _publish() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final skills = _skillsCtrl.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    ref.read(jobEcosystemProvider.notifier).publishRecruiterJob(
          title: _titleCtrl.text,
          location: _locationCtrl.text,
          type: _typeNotifier.value,
          workMode: _modeNotifier.value,
          careerTrack: _trackNotifier.value,
          experienceLevel: _typeNotifier.value == 'Internship'
              ? 'Intern / Final Year'
              : 'Entry / Junior',
          salaryRange: _salaryCtrl.text,
          deadline: _deadlineCtrl.text,
          description: _descCtrl.text.trim().isEmpty
              ? 'Join our engineering team to ship high-impact features using modern architecture.'
              : _descCtrl.text,
          requiredSkills: skills,
        );

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, bottomInset + 22.h),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: AppColor.cardBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              14.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Publish New Job Opportunity',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              4.verticalSpace,
              Text(
                'Published roles go live immediately in the Student Marketplace with automatic AI skill matching.',
                style: TextStyle(fontSize: 12.sp, color: AppColor.textSecondary),
              ),
              16.verticalSpace,
              _label('Job Title *'),
              TextFormField(
                controller: _titleCtrl,
                validator: (v) => (v == null || v.trim().length < 3)
                    ? 'Enter a valid job title'
                    : null,
                decoration: const InputDecoration(
                  hintText: 'e.g. Junior Flutter Engineer',
                ),
              ),
              12.verticalSpace,
              _label('Target Career Stack'),
              ValueListenableBuilder<String>(
                valueListenable: _trackNotifier,
                builder: (_, selected, _) => Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: _tracks.map((t) {
                    final active = t == selected;
                    return ChoiceChip(
                      label: Text(t, style: TextStyle(fontSize: 11.sp)),
                      selected: active,
                      selectedColor: AppColor.recruiterAccent,
                      labelStyle: TextStyle(
                        color: active ? Colors.white : AppColor.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => _trackNotifier.value = t,
                    );
                  }).toList(),
                ),
              ),
              12.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Employment Type'),
                        ValueListenableBuilder<String>(
                          valueListenable: _typeNotifier,
                          builder: (_, val, _) => DropdownButtonFormField<String>(
                            initialValue: val,
                            items: _types
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(
                                      e,
                                      style: TextStyle(fontSize: 12.5.sp),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) _typeNotifier.value = v;
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  10.horizontalSpace,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Work Mode'),
                        ValueListenableBuilder<String>(
                          valueListenable: _modeNotifier,
                          builder: (_, val, _) => DropdownButtonFormField<String>(
                            initialValue: val,
                            items: _modes
                                .map(
                                  (e) => DropdownMenuItem(
                                    value: e,
                                    child: Text(
                                      e,
                                      style: TextStyle(fontSize: 12.5.sp),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) _modeNotifier.value = v;
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              12.verticalSpace,
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Location *'),
                        TextFormField(
                          controller: _locationCtrl,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                      ],
                    ),
                  ),
                  10.horizontalSpace,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Salary Range *'),
                        TextFormField(
                          controller: _salaryCtrl,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              12.verticalSpace,
              _label('Required Skills (comma-separated)'),
              TextFormField(
                controller: _skillsCtrl,
                decoration: const InputDecoration(
                  hintText: 'Flutter, Dart, Supabase, REST API, Git',
                ),
              ),
              12.verticalSpace,
              _label('Application Deadline'),
              TextFormField(
                controller: _deadlineCtrl,
                decoration: const InputDecoration(hintText: '28 Feb 2027'),
              ),
              12.verticalSpace,
              _label('Role Description'),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText:
                      'Describe responsibilities, tech stack, and growth opportunities...',
                ),
              ),
              18.verticalSpace,
              LearnovaPrimaryButton(
                id: 'publish_recruiter_job_btn',
                label: 'Publish Job Live',
                backgroundColor: AppColor.recruiterAccent,
                leadingIcon: Icons.rocket_launch_rounded,
                onPressed: _publish,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.sp,
          fontWeight: FontWeight.w700,
          color: AppColor.textPrimary,
        ),
      ),
    );
  }
}
