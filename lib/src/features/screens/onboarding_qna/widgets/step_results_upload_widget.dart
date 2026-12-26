import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../features/academic_ocr/presentation/utils/academic_scan_actions.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../../result_analyzer/widgets/manual_grade_dialog.dart';
import '../provider/onboarding_provider.dart';

class StepResultsUploadWidget extends ConsumerWidget {
  const StepResultsUploadWidget({super.key});

  Future<void> _runScanAndComplete(
    BuildContext context,
    WidgetRef ref,
    Future<bool> Function() runner,
  ) async {
    final saved = await runner();
    if (saved) {
      await ref.read(onboardingProvider.notifier).completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Step 5: Academic Transcript (Optional)',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            color: AppColor.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        6.verticalSpace,
        Text(
          'Scan a semester marksheet photo or upload a PDF transcript to initialize your career compatibility profile immediately.',
          style: TextStyle(
            fontSize: 12.5.sp,
            color: AppColor.textSecondary,
            height: 1.45,
          ),
        ),
        18.verticalSpace,
        Row(
          children: [
            Expanded(
              child: _buildUploadCard(
                icon: Icons.camera_alt_rounded,
                title: 'Camera',
                subtitle: 'Viewfinder & Crop',
                accent: AppColor.primary,
                onTap: () => _runScanAndComplete(
                  context,
                  ref,
                  () => AcademicScanActions.openCameraScanner(context),
                ),
              ),
            ),
            10.horizontalSpace,
            Expanded(
              child: _buildUploadCard(
                icon: Icons.photo_library_rounded,
                title: 'Gallery',
                subtitle: 'Crop Image',
                accent: AppColor.accentSecondary,
                onTap: () => _runScanAndComplete(
                  context,
                  ref,
                  () => AcademicScanActions.pickGalleryAndCrop(context),
                ),
              ),
            ),
            10.horizontalSpace,
            Expanded(
              child: _buildUploadCard(
                icon: Icons.picture_as_pdf_rounded,
                title: 'PDF File',
                subtitle: 'Grade Report',
                accent: AppColor.info,
                onTap: () => _runScanAndComplete(
                  context,
                  ref,
                  () => AcademicScanActions.pickPdfAndExtract(context, ref),
                ),
              ),
            ),
          ],
        ),
        14.verticalSpace,
        InkWell(
          onTap: () async {
            final added = await showDialog<bool>(
              context: context,
              builder: (_) => const ManualGradeDialog(),
            );
            if (added == true) {
              await ref.read(onboardingProvider.notifier).completeOnboarding();
            }
          },
          borderRadius: BorderRadius.circular(16.r),
          child: Container(
            padding: EdgeInsets.all(14.r),
            decoration: BoxDecoration(
              color: AppColor.surface,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: AppColor.cardBorder),
            ),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.r),
                  decoration: BoxDecoration(
                    color: AppColor.primarySubtle,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    Icons.edit_note_rounded,
                    color: AppColor.primary,
                    size: 20.sp,
                  ),
                ),
                12.horizontalSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Enter Grades Manually',
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      Text(
                        'Add an initial course result now',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColor.textMuted,
                  size: 20.sp,
                ),
              ],
            ),
          ),
        ),
        22.verticalSpace,
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () {
              ref.read(onboardingProvider.notifier).skipResultUpload();
            },
            child: const Text('Skip for Now & Go to Dashboard'),
          ),
        ),
      ],
    );
  }

  Widget _buildUploadCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: AppColor.surface,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: AppColor.cardBorder),
        ),
        child: Column(
          children: [
            Container(
              padding: EdgeInsets.all(10.r),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: accent, size: 22.sp),
            ),
            10.verticalSpace,
            Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textPrimary,
              ),
            ),
            2.verticalSpace,
            Text(
              subtitle,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.sp,
                color: AppColor.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
