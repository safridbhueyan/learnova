import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import 'widgets/academic_growth_chart_widget.dart';
import 'widgets/ai_detected_tech_stack_widget.dart';
import 'widgets/subject_grade_list_widget.dart';
import 'widgets/transcript_photo_scanner_widget.dart';

class ResultAnalyzerScreen extends ConsumerWidget {
  const ResultAnalyzerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColor.background,
      appBar: AppBar(
        title: const Text('Transcript OCR Studio'),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 28.h),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScaleFadeEntrance(
              delay: Duration.zero,
              child: TranscriptPhotoScannerWidget(),
            ),
            SizedBox(height: 18),
            ScaleFadeEntrance(
              delay: Duration(milliseconds: 70),
              child: SubjectGradeListWidget(),
            ),
            SizedBox(height: 18),
            ScaleFadeEntrance(
              delay: Duration(milliseconds: 140),
              child: AcademicGrowthChartWidget(),
            ),
            SizedBox(height: 20),
            ScaleFadeEntrance(
              delay: Duration(milliseconds: 210),
              child: AIDetectedTechStackWidget(),
            ),
          ],
        ),
      ),
    );
  }
}
