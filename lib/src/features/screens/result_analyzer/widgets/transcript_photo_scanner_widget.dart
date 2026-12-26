import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../features/academic_ocr/presentation/utils/academic_scan_actions.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import 'manual_grade_dialog.dart';

class TranscriptPhotoScannerWidget extends ConsumerWidget {
  const TranscriptPhotoScannerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        gradient: AppColor.heroGradient,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: AppColor.accent.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'ML KIT + PDF OCR ENGINE',
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.accent,
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          12.verticalSpace,
          Text(
            'Scan Academic Result Sheet',
            style: TextStyle(
              fontSize: 19.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textOnPrimary,
              letterSpacing: -0.4,
            ),
          ),
          6.verticalSpace,
          Text(
            'Capture a photo, crop your marksheet table, or upload a PDF transcript. Every extracted course is confidence-scored for verification before saving.',
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColor.textOnPrimary.withValues(alpha: 0.78),
              height: 1.45,
            ),
          ),
          18.verticalSpace,
          Row(
            children: [
              Expanded(
                child: _buildCaptureTile(
                  icon: Icons.camera_alt_rounded,
                  title: 'Camera',
                  subtitle: 'Viewfinder',
                  accent: AppColor.accent,
                  onTap: () => AcademicScanActions.openCameraScanner(context),
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: _buildCaptureTile(
                  icon: Icons.photo_library_rounded,
                  title: 'Gallery',
                  subtitle: 'Crop Photo',
                  accent: AppColor.primaryLight,
                  onTap: () => AcademicScanActions.pickGalleryAndCrop(context),
                ),
              ),
              10.horizontalSpace,
              Expanded(
                child: _buildCaptureTile(
                  icon: Icons.picture_as_pdf_rounded,
                  title: 'PDF / File',
                  subtitle: 'Grade Report',
                  accent: AppColor.info,
                  onTap: () =>
                      AcademicScanActions.pickPdfAndExtract(context, ref),
                ),
              ),
            ],
          ),
          12.verticalSpace,
          InkWell(
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (_) => const ManualGradeDialog(),
              );
            },
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              padding: EdgeInsets.symmetric(vertical: 11.h, horizontal: 14.w),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    color: AppColor.textOnPrimary,
                    size: 18.sp,
                  ),
                  8.horizontalSpace,
                  Flexible(
                    child: Text(
                      'Enter Single Subject Grade Manually',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textOnPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCaptureTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Column(
          children: [
            Icon(icon, color: accent, size: 24.sp),
            8.verticalSpace,
            Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w800,
                color: AppColor.textOnPrimary,
              ),
            ),
            2.verticalSpace,
            Text(
              subtitle,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.sp,
                color: AppColor.textOnPrimary.withValues(alpha: 0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
