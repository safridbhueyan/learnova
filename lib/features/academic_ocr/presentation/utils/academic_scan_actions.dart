import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/grading_scale.dart';
import '../../../../src/features/screens/marksheet/provider/marksheet_provider.dart';
import '../../../../src/features/screens/result_analyzer/widgets/crop_image_screen.dart';
import '../../../../src/features/screens/result_analyzer/widgets/in_app_camera_screen.dart';
import '../../data/services/academic_ocr_service.dart';
import '../screens/ocr_verification_screen.dart';

/// Shared helper launching the full Camera, Gallery Image, or PDF Document
/// OCR extraction & verification workflow from any screen.
abstract final class AcademicScanActions {
  static Future<bool> openCameraScanner(
    BuildContext context, {
    String? targetSemesterSlot,
  }) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            InAppCameraScreen(targetSemesterSlot: targetSemesterSlot),
      ),
    );
    return saved == true;
  }

  static Future<bool> pickGalleryAndCrop(
    BuildContext context, {
    String? targetSemesterSlot,
  }) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 96,
    );
    if (file == null || !context.mounted) return false;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CropImageScreen(
          imagePath: file.path,
          sourceName: 'Gallery Image',
          targetSemesterSlot: targetSemesterSlot,
        ),
      ),
    );
    return saved == true;
  }

  static Future<bool> pickPdfAndExtract(
    BuildContext context,
    WidgetRef ref, {
    String? targetSemesterSlot,
  }) async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final path = picked?.path;
    if (path == null || !context.mounted) return false;

    final lower = path.toLowerCase();
    if (!lower.endsWith('.pdf')) {
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => CropImageScreen(
            imagePath: path,
            sourceName: 'Document File',
            targetSemesterSlot: targetSemesterSlot,
          ),
        ),
      );
      return saved == true;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColor.accent),
      ),
    );

    try {
      final fallbackSem =
          targetSemesterSlot ?? ref.read(marksheetProvider).selectedSemester;
      final extraction = await ref
          .read(academicOcrServiceProvider)
          .extractFromPdf(
            pdfFilePath: path,
            scale: GradingScale.ugcStandard4,
            fallbackSemesterSlot: fallbackSem,
          );

      if (!context.mounted) return false;
      Navigator.of(context).pop();

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => OcrVerificationScreen(initialExtraction: extraction),
        ),
      );
      return saved == true;
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to parse PDF transcript: $e')),
        );
      }
      return false;
    }
  }
}
