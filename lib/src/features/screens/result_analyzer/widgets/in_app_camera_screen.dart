import 'package:camera/camera.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../../core/utils/grading_scale.dart';
import '../../../../../features/academic_ocr/data/services/academic_ocr_service.dart';
import '../../../../../features/academic_ocr/presentation/screens/ocr_verification_screen.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../../marksheet/provider/marksheet_provider.dart';
import 'crop_image_screen.dart';

class CameraState {
  final CameraController? controller;
  final bool isInitialized;
  final bool isCapturing;
  final int selectedCameraIndex;
  final FlashMode flashMode;
  final Offset? lastFocusScreenPoint;
  final bool showFocusRing;
  final String? errorMessage;

  const CameraState({
    this.controller,
    required this.isInitialized,
    required this.isCapturing,
    required this.selectedCameraIndex,
    required this.flashMode,
    this.lastFocusScreenPoint,
    this.showFocusRing = false,
    this.errorMessage,
  });

  CameraState copyWith({
    CameraController? controller,
    bool clearController = false,
    bool? isInitialized,
    bool? isCapturing,
    int? selectedCameraIndex,
    FlashMode? flashMode,
    Offset? lastFocusScreenPoint,
    bool? showFocusRing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CameraState(
      controller: clearController ? null : (controller ?? this.controller),
      isInitialized: isInitialized ?? this.isInitialized,
      isCapturing: isCapturing ?? this.isCapturing,
      selectedCameraIndex: selectedCameraIndex ?? this.selectedCameraIndex,
      flashMode: flashMode ?? this.flashMode,
      lastFocusScreenPoint: lastFocusScreenPoint ?? this.lastFocusScreenPoint,
      showFocusRing: showFocusRing ?? this.showFocusRing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CameraNotifier extends AutoDisposeNotifier<CameraState> {
  List<CameraDescription> _cameras = [];
  bool _isDisposed = false;
  bool _isInitializing = false;
  int _focusToken = 0;

  @override
  CameraState build() {
    _isDisposed = false;
    ref.onDispose(() {
      _isDisposed = true;
      final ctrl = state.controller;
      ctrl?.dispose();
    });
    Future.microtask(_initCamera);
    return const CameraState(
      isInitialized: false,
      isCapturing: false,
      selectedCameraIndex: -1,
      flashMode: FlashMode.off,
    );
  }

  Future<void> _initCamera({int? preferredIndex}) async {
    if (_isInitializing || _isDisposed) return;
    _isInitializing = true;

    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
      }
      if (_isDisposed) return;

      if (_cameras.isEmpty) {
        state = state.copyWith(
          isInitialized: false,
          clearController: true,
          errorMessage:
              'No camera sensor detected on this device. Use Gallery or PDF upload below.',
        );
        return;
      }

      // Always prefer the rear-facing camera for document scanning on first load.
      int targetIndex = preferredIndex ?? state.selectedCameraIndex;
      if (targetIndex < 0 || targetIndex >= _cameras.length) {
        final backIdx = _cameras.indexWhere(
          (cam) => cam.lensDirection == CameraLensDirection.back,
        );
        targetIndex = backIdx >= 0 ? backIdx : 0;
      }

      final previous = state.controller;
      if (previous != null) {
        state = state.copyWith(isInitialized: false, clearController: true);
        try {
          await previous.dispose();
        } catch (_) {}
      }
      if (_isDisposed) return;

      final controller = CameraController(
        _cameras[targetIndex],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await controller.initialize();
      if (_isDisposed) {
        await controller.dispose();
        return;
      }

      try {
        await controller.setFocusMode(FocusMode.auto);
      } catch (_) {}
      try {
        await controller.setExposureMode(ExposureMode.auto);
      } catch (_) {}
      try {
        await controller.setFlashMode(state.flashMode);
      } catch (_) {}

      state = state.copyWith(
        controller: controller,
        isInitialized: true,
        selectedCameraIndex: targetIndex,
        clearError: true,
      );
    } catch (e) {
      if (_isDisposed) return;
      state = state.copyWith(
        isInitialized: false,
        clearController: true,
        errorMessage:
            'Camera unavailable ($e). Retry or use Gallery / PDF upload below.',
      );
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> retryCamera() async {
    await _initCamera();
  }

  Future<void> pausePreview() async {
    final c = state.controller;
    if (c == null || !state.isInitialized) return;
    try {
      await c.pausePreview();
    } catch (_) {}
  }

  Future<void> resumePreview() async {
    final c = state.controller;
    if (c == null || !state.isInitialized) {
      await _initCamera();
      return;
    }
    try {
      await c.resumePreview();
    } catch (_) {
      await _initCamera();
    }
  }

  Future<void> focusAt({
    required Offset localScreenPoint,
    required Offset normalizedPreviewPoint,
  }) async {
    final c = state.controller;
    if (c == null || !state.isInitialized) return;

    final clamped = Offset(
      normalizedPreviewPoint.dx.clamp(0.05, 0.95),
      normalizedPreviewPoint.dy.clamp(0.05, 0.95),
    );
    final currentToken = ++_focusToken;
    state = state.copyWith(
      lastFocusScreenPoint: localScreenPoint,
      showFocusRing: true,
    );

    try {
      await c.setFocusPoint(clamped);
    } catch (_) {}
    try {
      await c.setExposurePoint(clamped);
    } catch (_) {}

    Future.delayed(const Duration(milliseconds: 900), () {
      if (!_isDisposed && currentToken == _focusToken) {
        state = state.copyWith(showFocusRing: false);
      }
    });
  }

  Future<void> toggleFlash() async {
    final c = state.controller;
    if (c == null || !state.isInitialized) return;
    final nextMode = switch (state.flashMode) {
      FlashMode.off => FlashMode.torch,
      FlashMode.torch => FlashMode.auto,
      _ => FlashMode.off,
    };

    try {
      await c.setFlashMode(nextMode);
      state = state.copyWith(flashMode: nextMode);
    } catch (_) {}
  }

  Future<void> switchCamera() async {
    if (_cameras.length <= 1 || _isInitializing) return;
    final nextIndex = (state.selectedCameraIndex + 1) % _cameras.length;
    await _initCamera(preferredIndex: nextIndex);
  }

  Future<XFile?> takePicture() async {
    if (state.isCapturing) return null;
    final c = state.controller;
    if (c == null || !c.value.isInitialized || c.value.isTakingPicture) {
      return null;
    }

    state = state.copyWith(isCapturing: true, clearError: true);
    try {
      // Lock focus cleanly for sharper OCR capture when supported.
      try {
        await c.setFocusMode(FocusMode.auto);
      } catch (_) {}
      final file = await c.takePicture();
      if (!_isDisposed) {
        state = state.copyWith(isCapturing: false);
      }
      return file;
    } catch (e) {
      if (!_isDisposed) {
        state = state.copyWith(
          isCapturing: false,
          errorMessage: 'Capture failed: $e',
        );
      }
      return null;
    }
  }
}

final cameraNotifierProvider =
    NotifierProvider.autoDispose<CameraNotifier, CameraState>(
      CameraNotifier.new,
    );

class InAppCameraScreen extends ConsumerStatefulWidget {
  final String? targetSemesterSlot;

  const InAppCameraScreen({
    super.key,
    this.targetSemesterSlot,
  });

  @override
  ConsumerState<InAppCameraScreen> createState() => _InAppCameraScreenState();
}

class _InAppCameraScreenState extends ConsumerState<InAppCameraScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState appState) {
    final notifier = ref.read(cameraNotifierProvider.notifier);
    if (appState == AppLifecycleState.inactive ||
        appState == AppLifecycleState.paused) {
      notifier.pausePreview();
    } else if (appState == AppLifecycleState.resumed) {
      notifier.resumePreview();
    }
  }

  Future<void> _handleCapture() async {
    final file = await ref.read(cameraNotifierProvider.notifier).takePicture();
    if (file == null || !mounted) return;

    await ref.read(cameraNotifierProvider.notifier).pausePreview();
    if (!mounted) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CropImageScreen(
          imagePath: file.path,
          sourceName: 'Camera Capture',
          targetSemesterSlot: widget.targetSemesterSlot,
        ),
      ),
    );

    if (!mounted) return;
    if (saved == true) {
      Navigator.of(context).pop(true);
    } else {
      await ref.read(cameraNotifierProvider.notifier).resumePreview();
    }
  }

  Future<void> _handleGalleryPick() async {
    await ref.read(cameraNotifierProvider.notifier).pausePreview();
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 96,
    );
    if (!mounted) return;
    if (file == null) {
      await ref.read(cameraNotifierProvider.notifier).resumePreview();
      return;
    }

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => CropImageScreen(
          imagePath: file.path,
          sourceName: 'Gallery Image',
          targetSemesterSlot: widget.targetSemesterSlot,
        ),
      ),
    );

    if (!mounted) return;
    if (saved == true) {
      Navigator.of(context).pop(true);
    } else {
      await ref.read(cameraNotifierProvider.notifier).resumePreview();
    }
  }

  Future<void> _handlePdfPick() async {
    await ref.read(cameraNotifierProvider.notifier).pausePreview();
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );
    final path = picked?.path;
    if (!mounted) return;
    if (path == null) {
      await ref.read(cameraNotifierProvider.notifier).resumePreview();
      return;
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
          widget.targetSemesterSlot ??
          ref.read(marksheetProvider).selectedSemester;
      final extraction = await ref
          .read(academicOcrServiceProvider)
          .extractFromPdf(
            pdfFilePath: path,
            scale: GradingScale.ugcStandard4,
            fallbackSemesterSlot: fallbackSem,
          );

      if (!mounted) return;
      Navigator.of(context).pop(); // close loading spinner

      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => OcrVerificationScreen(initialExtraction: extraction),
        ),
      );
      if (!mounted) return;
      if (saved == true) {
        Navigator.of(context).pop(true);
      } else {
        await ref.read(cameraNotifierProvider.notifier).resumePreview();
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      await ref.read(cameraNotifierProvider.notifier).resumePreview();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF parsing failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cameraState = ref.watch(cameraNotifierProvider);
    final controller = cameraState.controller;

    return Scaffold(
      backgroundColor: AppColor.primaryDark,
      body: Stack(
        children: [
          // 1. Distortion-Free True Aspect Ratio Viewfinder (with contain so edges aren't silently clipped)
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (cameraState.isInitialized && controller != null) {
                  final previewSize = controller.value.previewSize;
                  final isPortrait =
                      MediaQuery.orientationOf(context) == Orientation.portrait;
                  final previewW = isPortrait
                      ? (previewSize?.height ?? constraints.maxWidth)
                      : (previewSize?.width ?? constraints.maxWidth);
                  final previewH = isPortrait
                      ? (previewSize?.width ?? constraints.maxHeight)
                      : (previewSize?.height ?? constraints.maxHeight);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (details) {
                      final nx =
                          details.localPosition.dx / constraints.maxWidth;
                      final ny =
                          details.localPosition.dy / constraints.maxHeight;
                      ref.read(cameraNotifierProvider.notifier).focusAt(
                            localScreenPoint: details.localPosition,
                            normalizedPreviewPoint: Offset(nx, ny),
                          );
                    },
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Center(
                          child: FittedBox(
                            fit: BoxFit.contain,
                            child: SizedBox(
                              width: previewW,
                              height: previewH,
                              child: CameraPreview(controller),
                            ),
                          ),
                        ),
                        if (cameraState.showFocusRing &&
                            cameraState.lastFocusScreenPoint != null)
                          Positioned(
                            left: cameraState.lastFocusScreenPoint!.dx - 32,
                            top: cameraState.lastFocusScreenPoint!.dy - 32,
                            child: IgnorePointer(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColor.accent,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }

                return Container(
                  color: AppColor.primaryDark,
                  padding: EdgeInsets.symmetric(horizontal: 32.w),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.document_scanner_rounded,
                        size: 56.sp,
                        color: AppColor.accent,
                      ),
                      16.verticalSpace,
                      Text(
                        'Learnova Transcript Scanner',
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textOnPrimary,
                        ),
                      ),
                      8.verticalSpace,
                      Text(
                        cameraState.errorMessage ?? 'Starting optical sensor...',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: AppColor.textMuted,
                        ),
                      ),
                      if (cameraState.errorMessage != null) ...[
                        16.verticalSpace,
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColor.textOnPrimary,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                          onPressed: () => ref
                              .read(cameraNotifierProvider.notifier)
                              .retryCamera(),
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry Camera'),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),

          // 2. Document Alignment Frame
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                margin: EdgeInsets.fromLTRB(20.w, 108.h, 20.w, 148.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22.r),
                  border: Border.all(
                    color: AppColor.accent.withValues(alpha: 0.85),
                    width: 2,
                  ),
                ),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Container(
                    margin: EdgeInsets.only(top: 14.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 6.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Keep all course codes & grades inside frame • Tap to focus',
                      style: TextStyle(
                        fontSize: 10.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textOnPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // 3. Top Controls Bar
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildGlassIconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 7.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 15.sp,
                          color: AppColor.accent,
                        ),
                        6.horizontalSpace,
                        Text(
                          'ML Kit HD OCR',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColor.textOnPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      _buildGlassIconButton(
                        icon: switch (cameraState.flashMode) {
                          FlashMode.torch => Icons.flash_on_rounded,
                          FlashMode.auto => Icons.flash_auto_rounded,
                          _ => Icons.flash_off_rounded,
                        },
                        iconColor: cameraState.flashMode == FlashMode.torch
                            ? AppColor.accent
                            : AppColor.textOnPrimary,
                        onTap: () => ref
                            .read(cameraNotifierProvider.notifier)
                            .toggleFlash(),
                      ),
                      8.horizontalSpace,
                      _buildGlassIconButton(
                        icon: Icons.cameraswitch_rounded,
                        onTap: () => ref
                            .read(cameraNotifierProvider.notifier)
                            .switchCamera(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 4. Bottom Dock (Gallery | Shutter | PDF File)
          Positioned(
            left: 20.w,
            right: 20.w,
            bottom: 28.h,
            child: SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 14.h),
                decoration: BoxDecoration(
                  color: AppColor.primaryDark.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(32.r),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildDockOption(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      onTap: _handleGalleryPick,
                    ),
                    GestureDetector(
                      onTap:
                          (!cameraState.isInitialized || cameraState.isCapturing)
                          ? null
                          : _handleCapture,
                      child: Container(
                        width: 68.r,
                        height: 68.r,
                        padding: EdgeInsets.all(4.r),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColor.accent,
                            width: 3,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: cameraState.isInitialized
                                ? AppColor.textOnPrimary
                                : AppColor.textMuted,
                          ),
                          child: cameraState.isCapturing
                              ? Padding(
                                  padding: EdgeInsets.all(16.r),
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppColor.primary,
                                  ),
                                )
                              : Icon(
                                  Icons.camera_alt_rounded,
                                  color: AppColor.primaryDark,
                                  size: 28.sp,
                                ),
                        ),
                      ),
                    ),
                    _buildDockOption(
                      icon: Icons.picture_as_pdf_outlined,
                      label: 'PDF File',
                      onTap: _handlePdfPick,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassIconButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = AppColor.textOnPrimary,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(10.r),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: iconColor, size: 20.sp),
      ),
    );
  }

  Widget _buildDockOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColor.textOnPrimary, size: 22.sp),
            4.verticalSpace,
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w700,
                color: AppColor.textOnPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
