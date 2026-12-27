import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../app/theme/career_track_theme.dart';
import '../../../../../core/widgets/learnova_buttons.dart';
import '../../../../../features/recruiter/application/job_ecosystem_provider.dart';
import '../../../../core/models/job_match_model.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../../student_profile/provider/student_profile_provider.dart';

class JobApplySheet extends ConsumerStatefulWidget {
  final JobMatchModel job;

  const JobApplySheet({super.key, required this.job});

  static Future<bool?> open(BuildContext context, {required JobMatchModel job}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      builder: (_) => JobApplySheet(job: job),
    );
  }

  @override
  ConsumerState<JobApplySheet> createState() => _JobApplySheetState();
}

class _JobApplySheetState extends ConsumerState<JobApplySheet> {
  late final TextEditingController _portfolioCtrl;
  late final TextEditingController _coverLetterCtrl;
  late final ValueNotifier<String> _cvNameNotifier;

  @override
  void initState() {
    super.initState();
    _portfolioCtrl = TextEditingController(text: 'https://github.com/');
    _coverLetterCtrl = TextEditingController();
    _cvNameNotifier = ValueNotifier<String>('Learnova_Auto_Resume.pdf');
  }

  @override
  void dispose() {
    _portfolioCtrl.dispose();
    _coverLetterCtrl.dispose();
    _cvNameNotifier.dispose();
    super.dispose();
  }

  Future<void> _pickCvFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'doc', 'docx'],
      );
      if (files.isNotEmpty) {
        _cvNameNotifier.value = files.first.name;
      }
    } catch (_) {
      // Gracefully keep default resume name if picker is cancelled or unavailable.
    }
  }

  void _generateAiCoverLetter() {
    final student = ref.read(studentProfileProvider);
    final matched = widget.job.matchingSkills.isEmpty
        ? student.targetCareer
        : widget.job.matchingSkills.take(4).join(', ');
    _coverLetterCtrl.text =
        'Dear ${widget.job.company} Hiring Team,\n\n'
        'I am ${student.name}, a ${student.semester} ${student.department} student at ${student.university} '
        'maintaining a ${student.cgpa} CGPA with a primary focus on ${student.targetCareer}. '
        'My profile achieved a ${widget.job.matchPercentage}% Learnova compatibility score for the ${widget.job.title} role, '
        'backed by verified hands-on skills in $matched.\n\n'
        'I would be excited to contribute to ${widget.job.company} and discuss how my engineering projects align with your team.';
  }

  void _submit() {
    final student = ref.read(studentProfileProvider);
    final coverText = _coverLetterCtrl.text.trim().isEmpty
        ? 'Excited to apply for ${widget.job.title} at ${widget.job.company} with ${widget.job.matchPercentage}% skill match.'
        : _coverLetterCtrl.text.trim();

    ref.read(jobEcosystemProvider.notifier).submitApplication(
          job: widget.job,
          candidateName: student.name,
          candidateEmail: student.email,
          university: '${student.university} • ${student.department}',
          cgpa: double.tryParse(student.cgpa) ?? 3.5,
          track: student.targetCareer,
          coverLetter: coverText,
          portfolioUrl: _portfolioCtrl.text.trim(),
          cvFileName: _cvNameNotifier.value,
        );

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final palette = ref.watch(activeCareerThemeProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, bottomInset + 20.h),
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
                LearnovaBadgePill(
                  label: '${widget.job.matchPercentage}% AI MATCH',
                  foregroundColor: AppColor.mastered,
                  backgroundColor: AppColor.masteredLight,
                  icon: Icons.auto_awesome_rounded,
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20.r,
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
            6.verticalSpace,
            Text(
              'Apply for ${widget.job.title}',
              style: TextStyle(
                fontSize: 18.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textPrimary,
              ),
            ),
            3.verticalSpace,
            Text(
              '${widget.job.company} • ${widget.job.location} (${widget.job.workMode})',
              style: TextStyle(
                fontSize: 12.sp,
                color: AppColor.textSecondary,
              ),
            ),
            16.verticalSpace,

            // CV Attachment Picker
            Text(
              'Attach Resume / CV (PDF or DOCX)',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColor.textPrimary,
              ),
            ),
            8.verticalSpace,
            ValueListenableBuilder<String>(
              valueListenable: _cvNameNotifier,
              builder: (context, fileName, _) {
                return Material(
                  color: palette.primarySubtle,
                  borderRadius: BorderRadius.circular(14.r),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _pickCvFile,
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14.w,
                        vertical: 12.h,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.picture_as_pdf_rounded,
                            color: palette.primary,
                            size: 22.r,
                          ),
                          10.horizontalSpace,
                          Expanded(
                            child: Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColor.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              fontWeight: FontWeight.w800,
                              color: palette.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            14.verticalSpace,

            // Portfolio URL
            Text(
              'GitHub / Portfolio Link',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: AppColor.textPrimary,
              ),
            ),
            6.verticalSpace,
            TextField(
              controller: _portfolioCtrl,
              style: TextStyle(fontSize: 13.sp, color: AppColor.textPrimary),
              decoration: InputDecoration(
                hintText: 'https://github.com/your-username',
                prefixIcon: Icon(
                  Icons.link_rounded,
                  size: 18.r,
                  color: AppColor.textMuted,
                ),
              ),
            ),
            14.verticalSpace,

            // Cover Letter + AI Draft Generator
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cover Letter',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColor.textPrimary,
                  ),
                ),
                GestureDetector(
                  onTap: _generateAiCoverLetter,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 4.h,
                    ),
                    decoration: BoxDecoration(
                      color: palette.primarySubtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 13.r,
                          color: palette.primary,
                        ),
                        4.horizontalSpace,
                        Text(
                          'AI Draft Cover Letter',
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
            8.verticalSpace,
            TextField(
              controller: _coverLetterCtrl,
              maxLines: 5,
              style: TextStyle(fontSize: 12.5.sp, color: AppColor.textPrimary),
              decoration: const InputDecoration(
                hintText:
                    'Highlight your projects, roadmap completions, and why you fit this role...',
              ),
            ),
            18.verticalSpace,

            LearnovaPrimaryButton(
              id: 'submit_job_app_${widget.job.id}',
              label: 'Submit Application',
              backgroundColor: palette.primary,
              leadingIcon: Icons.send_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
