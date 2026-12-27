import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../core/utils/grading_scale.dart';
import '../../../../../features/academic_ocr/data/services/academic_ocr_service.dart';
import '../../../../../features/academic_ocr/data/services/image_crop_preprocessor.dart';
import '../../../../../features/academic_ocr/presentation/screens/ocr_verification_screen.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../../marksheet/provider/marksheet_provider.dart';

class _CropStudioState {
  final int quarterTurns;
  final NormalizedCropBox cropBox;
  final String activePreset;
  final int? rawWidth;
  final int? rawHeight;
  final bool isProcessing;
  final String? errorMessage;

  const _CropStudioState({
    this.quarterTurns = 0,
    this.cropBox = const NormalizedCropBox(
      left: 0.04,
      top: 0.04,
      right: 0.96,
      bottom: 0.96,
    ),
    this.activePreset = 'Full Page',
    this.rawWidth,
    this.rawHeight,
    this.isProcessing = false,
    this.errorMessage,
  });

  /// Oriented aspect ratio (`width / height`) after applying `quarterTurns`.
  double get rotatedAspectRatio {
    final w = (rawWidth ?? 3).toDouble();
    final h = (rawHeight ?? 4).toDouble();
    if (w <= 0 || h <= 0) return 0.75;
    return (quarterTurns % 2 == 0) ? (w / h) : (h / w);
  }

  _CropStudioState copyWith({
    int? quarterTurns,
    NormalizedCropBox? cropBox,
    String? activePreset,
    int? rawWidth,
    int? rawHeight,
    bool? isProcessing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return _CropStudioState(
      quarterTurns: quarterTurns ?? this.quarterTurns,
      cropBox: cropBox ?? this.cropBox,
      activePreset: activePreset ?? this.activePreset,
      rawWidth: rawWidth ?? this.rawWidth,
      rawHeight: rawHeight ?? this.rawHeight,
      isProcessing: isProcessing ?? this.isProcessing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final _cropStudioProvider = NotifierProvider.autoDispose
    .family<_CropStudioNotifier, _CropStudioState, String>(
      _CropStudioNotifier.new,
    );

class _CropStudioNotifier
    extends AutoDisposeFamilyNotifier<_CropStudioState, String> {
  @override
  _CropStudioState build(String imagePath) {
    Future.microtask(() => _loadDimensions(imagePath));
    return const _CropStudioState();
  }

  Future<void> _loadDimensions(String imagePath) async {
    try {
      final dims = await ImageCropPreprocessor.readOrientedDimensions(imagePath);
      if (dims != null) {
        state = state.copyWith(rawWidth: dims.width, rawHeight: dims.height);
      }
    } catch (_) {}
  }

  void rotateLeft() {
    state = state.copyWith(
      quarterTurns: (state.quarterTurns + 3) % 4,
      clearError: true,
    );
  }

  void rotateRight() {
    state = state.copyWith(
      quarterTurns: (state.quarterTurns + 1) % 4,
      clearError: true,
    );
  }

  void reset() {
    state = state.copyWith(
      quarterTurns: 0,
      activePreset: 'Full Page',
      cropBox: const NormalizedCropBox(
        left: 0.04,
        top: 0.04,
        right: 0.96,
        bottom: 0.96,
      ),
      clearError: true,
    );
  }

  void applyPreset(String name, NormalizedCropBox box) {
    state = state.copyWith(
      activePreset: name,
      cropBox: box,
      clearError: true,
    );
  }

  void dragTopLeft(double normDx, double normDy) {
    final c = state.cropBox;
    state = state.copyWith(
      activePreset: 'Custom',
      cropBox: c.copyWith(
        left: (c.left + normDx).clamp(0.0, c.right - 0.12),
        top: (c.top + normDy).clamp(0.0, c.bottom - 0.12),
      ),
    );
  }

  void dragTopRight(double normDx, double normDy) {
    final c = state.cropBox;
    state = state.copyWith(
      activePreset: 'Custom',
      cropBox: c.copyWith(
        right: (c.right + normDx).clamp(c.left + 0.12, 1.0),
        top: (c.top + normDy).clamp(0.0, c.bottom - 0.12),
      ),
    );
  }

  void dragBottomLeft(double normDx, double normDy) {
    final c = state.cropBox;
    state = state.copyWith(
      activePreset: 'Custom',
      cropBox: c.copyWith(
        left: (c.left + normDx).clamp(0.0, c.right - 0.12),
        bottom: (c.bottom + normDy).clamp(c.top + 0.12, 1.0),
      ),
    );
  }

  void dragBottomRight(double normDx, double normDy) {
    final c = state.cropBox;
    state = state.copyWith(
      activePreset: 'Custom',
      cropBox: c.copyWith(
        right: (c.right + normDx).clamp(c.left + 0.12, 1.0),
        bottom: (c.bottom + normDy).clamp(c.top + 0.12, 1.0),
      ),
    );
  }

  void panBox(double normDx, double normDy) {
    final c = state.cropBox;
    final w = c.width;
    final h = c.height;
    final nextL = (c.left + normDx).clamp(0.0, 1.0 - w);
    final nextT = (c.top + normDy).clamp(0.0, 1.0 - h);
    state = state.copyWith(
      activePreset: 'Custom',
      cropBox: NormalizedCropBox(
        left: nextL,
        top: nextT,
        right: nextL + w,
        bottom: nextT + h,
      ),
    );
  }

  void setProcessing(bool value) {
    state = state.copyWith(isProcessing: value, clearError: value);
  }

  void setError(String msg) {
    state = state.copyWith(isProcessing: false, errorMessage: msg);
  }
}

class CropImageScreen extends ConsumerWidget {
  final String imagePath;
  final String sourceName;
  final String? targetSemesterSlot;
  final bool returnCroppedPathOnly;

  const CropImageScreen({
    super.key,
    required this.imagePath,
    required this.sourceName,
    this.targetSemesterSlot,
    this.returnCroppedPathOnly = false,
  });

  Rect _calculateContainedRect(Size viewport, double aspectRatio) {
    if (viewport.width <= 0 || viewport.height <= 0) return Rect.zero;
    final viewAspect = viewport.width / viewport.height;
    late final double renderW;
    late final double renderH;
    if (aspectRatio > viewAspect) {
      renderW = viewport.width;
      renderH = viewport.width / math.max(aspectRatio, 0.05);
    } else {
      renderH = viewport.height;
      renderW = viewport.height * aspectRatio;
    }
    final offsetX = (viewport.width - renderW) / 2.0;
    final offsetY = (viewport.height - renderH) / 2.0;
    return Rect.fromLTWH(offsetX, offsetY, renderW, renderH);
  }

  Future<void> _runRealCropAndOcr(BuildContext context, WidgetRef ref) async {
    final studioState = ref.read(_cropStudioProvider(imagePath));
    final notifier = ref.read(_cropStudioProvider(imagePath).notifier);

    if (!File(imagePath).existsSync()) {
      notifier.setError(
        'Selected image file could not be read. Please capture or choose a valid image.',
      );
      return;
    }

    notifier.setProcessing(true);
    try {
      final croppedPath = await ImageCropPreprocessor.cropRotateAndEnhance(
        sourcePath: imagePath,
        quarterTurns: studioState.quarterTurns,
        cropBox: studioState.cropBox,
      );

      if (returnCroppedPathOnly) {
        notifier.setProcessing(false);
        if (context.mounted) {
          Navigator.of(context).pop<String>(croppedPath);
        }
        return;
      }

      final fallbackSem =
          targetSemesterSlot ?? ref.read(marksheetProvider).selectedSemester;

      final extraction = await ref
          .read(academicOcrServiceProvider)
          .extractFromImage(
            originalFilePath: imagePath,
            croppedImagePath: croppedPath,
            scale: GradingScale.ugcStandard4,
            fallbackSemesterSlot: fallbackSem,
          );

      notifier.setProcessing(false);
      if (!context.mounted) return;

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => OcrVerificationScreen(initialExtraction: extraction),
        ),
      );

      if (saved == true && context.mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      notifier.setError('OCR extraction failed: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final studio = ref.watch(_cropStudioProvider(imagePath));
    final notifier = ref.read(_cropStudioProvider(imagePath).notifier);
    final fileExists = File(imagePath).existsSync();

    return Scaffold(
      backgroundColor: AppColor.primaryDark,
      appBar: AppBar(
        backgroundColor: AppColor.primaryDark,
        foregroundColor: AppColor.textOnPrimary,
        iconTheme: const IconThemeData(color: AppColor.textOnPrimary),
        title: Text(
          'Frame Course Table',
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
            color: AppColor.textOnPrimary,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Rotate Left 90°',
            onPressed: studio.isProcessing ? null : notifier.rotateLeft,
            icon: const Icon(Icons.rotate_90_degrees_ccw_rounded),
          ),
          IconButton(
            tooltip: 'Rotate Right 90°',
            onPressed: studio.isProcessing ? null : notifier.rotateRight,
            icon: const Icon(Icons.rotate_90_degrees_cw_rounded),
          ),
          IconButton(
            tooltip: 'Reset Frame',
            onPressed: studio.isProcessing ? null : notifier.reset,
            icon: const Icon(Icons.restart_alt_rounded, color: AppColor.accent),
          ),
          6.horizontalSpace,
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Preset Strip
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildPresetPill(
                      notifier: notifier,
                      active: studio.activePreset,
                      label: 'Full Page',
                      box: const NormalizedCropBox(
                        left: 0.04,
                        top: 0.04,
                        right: 0.96,
                        bottom: 0.96,
                      ),
                    ),
                    8.horizontalSpace,
                    _buildPresetPill(
                      notifier: notifier,
                      active: studio.activePreset,
                      label: 'Grades Table',
                      box: const NormalizedCropBox(
                        left: 0.03,
                        top: 0.22,
                        right: 0.97,
                        bottom: 0.86,
                      ),
                    ),
                    8.horizontalSpace,
                    _buildPresetPill(
                      notifier: notifier,
                      active: studio.activePreset,
                      label: 'Center Focus',
                      box: const NormalizedCropBox(
                        left: 0.08,
                        top: 0.15,
                        right: 0.92,
                        bottom: 0.85,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (studio.errorMessage != null)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
                child: Container(
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: AppColor.missing.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    studio.errorMessage!,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: AppColor.missingLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            // Real Pixel-Mapped Crop Canvas
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(16.r),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final viewport = Size(
                      constraints.maxWidth,
                      constraints.maxHeight,
                    );
                    final imageRect = _calculateContainedRect(
                      viewport,
                      studio.rotatedAspectRatio,
                    );

                    final cropPixelRect = Rect.fromLTRB(
                      imageRect.left +
                          studio.cropBox.left * imageRect.width,
                      imageRect.top +
                          studio.cropBox.top * imageRect.height,
                      imageRect.left +
                          studio.cropBox.right * imageRect.width,
                      imageRect.top +
                          studio.cropBox.bottom * imageRect.height,
                    );

                    final imgW = math.max(imageRect.width, 1.0);
                    final imgH = math.max(imageRect.height, 1.0);

                    return Stack(
                      children: [
                        // 1. Rendered Oriented & Rotated Image inside exact imageRect
                        Positioned.fromRect(
                          rect: imageRect,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: fileExists
                                ? RotatedBox(
                                    quarterTurns: studio.quarterTurns,
                                    child: Image.file(
                                      File(imagePath),
                                      fit: BoxFit.fill,
                                    ),
                                  )
                                : Container(
                                    color: AppColor.surfaceDarkElevated,
                                    child: Center(
                                      child: Text(
                                        'Image file unavailable',
                                        style: TextStyle(
                                          color: AppColor.textMuted,
                                          fontSize: 13.sp,
                                        ),
                                      ),
                                    ),
                                  ),
                          ),
                        ),

                        // 2. Dim Mask + Rule-of-Thirds Grid Painter
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _CropMaskPainter(
                                imageBounds: imageRect,
                                cropRect: cropPixelRect,
                                borderColor: AppColor.accent,
                              ),
                            ),
                          ),
                        ),

                        // 3. Pan-inside-crop-box gesture area
                        Positioned.fromRect(
                          rect: cropPixelRect,
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onPanUpdate: (d) {
                              notifier.panBox(
                                d.delta.dx / imgW,
                                d.delta.dy / imgH,
                              );
                            },
                          ),
                        ),

                        // 4. Precision Corner Drag Handles
                        _buildCornerHandle(
                          x: cropPixelRect.left,
                          y: cropPixelRect.top,
                          onDrag: (d) => notifier.dragTopLeft(
                            d.delta.dx / imgW,
                            d.delta.dy / imgH,
                          ),
                        ),
                        _buildCornerHandle(
                          x: cropPixelRect.right,
                          y: cropPixelRect.top,
                          onDrag: (d) => notifier.dragTopRight(
                            d.delta.dx / imgW,
                            d.delta.dy / imgH,
                          ),
                        ),
                        _buildCornerHandle(
                          x: cropPixelRect.left,
                          y: cropPixelRect.bottom,
                          onDrag: (d) => notifier.dragBottomLeft(
                            d.delta.dx / imgW,
                            d.delta.dy / imgH,
                          ),
                        ),
                        _buildCornerHandle(
                          x: cropPixelRect.right,
                          y: cropPixelRect.bottom,
                          onDrag: (d) => notifier.dragBottomRight(
                            d.delta.dx / imgW,
                            d.delta.dy / imgH,
                          ),
                        ),

                        if (studio.isProcessing)
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColor.primaryDark.withValues(
                                  alpha: 0.86,
                                ),
                                borderRadius: BorderRadius.circular(16.r),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const CircularProgressIndicator(
                                    color: AppColor.accent,
                                  ),
                                  16.verticalSpace,
                                  Text(
                                    'Cropping & Running Google ML Kit OCR...',
                                    style: TextStyle(
                                      fontSize: 14.5.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.textOnPrimary,
                                    ),
                                  ),
                                  6.verticalSpace,
                                  Text(
                                    'Enhancing contrast & reconstructing course rows',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      color: AppColor.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),

            // Bottom Studio Controls
            Container(
              padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
              decoration: BoxDecoration(
                color: AppColor.surfaceDarkElevated,
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColor.textOnPrimary,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                      ),
                      onPressed: studio.isProcessing
                          ? null
                          : () => Navigator.of(context).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  12.horizontalSpace,
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColor.accent,
                        foregroundColor: AppColor.textOnPrimary,
                        padding: EdgeInsets.symmetric(vertical: 14.h),
                      ),
                      onPressed: studio.isProcessing
                          ? null
                          : () => _runRealCropAndOcr(context, ref),
                      icon: Icon(Icons.document_scanner_rounded, size: 18.sp),
                      label: Text(
                        'Crop & Extract Marks',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCornerHandle({
    required double x,
    required double y,
    required GestureDragUpdateCallback onDrag,
  }) {
    const size = 36.0;
    return Positioned(
      left: x - size / 2,
      top: y - size / 2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: onDrag,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: AppColor.accent,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetPill({
    required _CropStudioNotifier notifier,
    required String active,
    required String label,
    required NormalizedCropBox box,
  }) {
    final selected = active == label;
    return GestureDetector(
      onTap: () => notifier.applyPreset(label, box),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected
              ? AppColor.primary
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w700,
            color: AppColor.textOnPrimary,
          ),
        ),
      ),
    );
  }
}

class _CropMaskPainter extends CustomPainter {
  final Rect imageBounds;
  final Rect cropRect;
  final Color borderColor;

  const _CropMaskPainter({
    required this.imageBounds,
    required this.cropRect,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final dimPaint = Paint()..color = Colors.black.withValues(alpha: 0.62);
    final outerPath = Path()..addRect(imageBounds);
    final cutoutPath = Path()
      ..addRRect(RRect.fromRectAndRadius(cropRect, const Radius.circular(8)));
    final maskPath = Path.combine(
      PathOperation.difference,
      outerPath,
      cutoutPath,
    );
    canvas.drawPath(maskPath, dimPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(cropRect, const Radius.circular(8)),
      borderPaint,
    );

    // Rule-of-thirds alignment grid
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 0.9;
    for (var i = 1; i <= 2; i++) {
      final gx = cropRect.left + (cropRect.width * i / 3.0);
      final gy = cropRect.top + (cropRect.height * i / 3.0);
      canvas.drawLine(
        Offset(gx, cropRect.top),
        Offset(gx, cropRect.bottom),
        gridPaint,
      );
      canvas.drawLine(
        Offset(cropRect.left, gy),
        Offset(cropRect.right, gy),
        gridPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CropMaskPainter oldDelegate) {
    return oldDelegate.cropRect != cropRect ||
        oldDelegate.imageBounds != imageBounds;
  }
}
