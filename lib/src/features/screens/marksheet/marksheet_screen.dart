import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../features/academic_ocr/presentation/utils/academic_scan_actions.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import 'provider/marksheet_provider.dart';
import 'widgets/add_semester_marks_dialog.dart';
import 'widgets/course_marks_table_widget.dart';
import 'widgets/marksheet_summary_card_widget.dart';

class MarksheetScreen extends ConsumerWidget {
  const MarksheetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final marksheetState = ref.watch(marksheetProvider);
    final selectedSem = marksheetState.selectedSemester;

    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: const Text('Semester Transcripts'),
        actions: [
          TextButton.icon(
            onPressed: () {
              showDialog<void>(
                context: context,
                builder: (_) => const AddSemesterMarksDialog(),
              );
            },
            icon: Icon(Icons.add_rounded, size: 18.sp, color: AppColor.primary),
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
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 28.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Horizontal Sleek Semester Pills
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: marksheetState.availableSemesters.map((sem) {
                  final isSelected = sem == selectedSem;
                  return Padding(
                    padding: EdgeInsets.only(right: 8.w),
                    child: GestureDetector(
                      onTap: () => ref
                          .read(marksheetProvider.notifier)
                          .selectSemester(sem),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: EdgeInsets.symmetric(
                          horizontal: 15.w,
                          vertical: 9.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColor.primaryDark
                              : AppColor.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: isSelected
                                ? AppColor.primaryDark
                                : AppColor.cardBorder,
                          ),
                        ),
                        child: Text(
                          sem,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColor.textOnPrimary
                                : AppColor.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            16.verticalSpace,

            const ScaleFadeEntrance(
              delay: Duration.zero,
              child: MarksheetSummaryCardWidget(),
            ),
            14.verticalSpace,

            // Real OCR Capture Bar (Camera | Gallery | PDF)
            Container(
              padding: EdgeInsets.all(14.r),
              decoration: BoxDecoration(
                color: AppColor.surface,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(color: AppColor.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Import $selectedSem Marksheet via OCR',
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w800,
                      color: AppColor.textPrimary,
                    ),
                  ),
                  10.verticalSpace,
                  Row(
                    children: [
                      Expanded(
                        child: _buildScanButton(
                          icon: Icons.camera_alt_outlined,
                          label: 'Camera',
                          filled: true,
                          onTap: () => AcademicScanActions.openCameraScanner(
                            context,
                            targetSemesterSlot: selectedSem,
                          ),
                        ),
                      ),
                      8.horizontalSpace,
                      Expanded(
                        child: _buildScanButton(
                          icon: Icons.photo_library_outlined,
                          label: 'Gallery',
                          filled: false,
                          onTap: () => AcademicScanActions.pickGalleryAndCrop(
                            context,
                            targetSemesterSlot: selectedSem,
                          ),
                        ),
                      ),
                      8.horizontalSpace,
                      Expanded(
                        child: _buildScanButton(
                          icon: Icons.picture_as_pdf_outlined,
                          label: 'PDF',
                          filled: false,
                          onTap: () => AcademicScanActions.pickPdfAndExtract(
                            context,
                            ref,
                            targetSemesterSlot: selectedSem,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            18.verticalSpace,

            const ScaleFadeEntrance(
              delay: Duration(milliseconds: 80),
              child: CourseMarksTableWidget(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScanButton({
    required IconData icon,
    required String label,
    required bool filled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 11.h, horizontal: 8.w),
        decoration: BoxDecoration(
          color: filled ? AppColor.primary : AppColor.surfaceLight,
          borderRadius: BorderRadius.circular(13.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16.sp,
              color: filled ? AppColor.textOnPrimary : AppColor.textPrimary,
            ),
            5.horizontalSpace,
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w700,
                  color: filled ? AppColor.textOnPrimary : AppColor.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
