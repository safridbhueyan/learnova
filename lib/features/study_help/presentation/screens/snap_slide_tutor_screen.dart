import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../src/core/theme/theme_extension/color_scheme.dart';
import '../../application/snap_slide_provider.dart';
import '../../application/study_help_provider.dart';

class SnapSlideTutorScreen extends ConsumerStatefulWidget {
  const SnapSlideTutorScreen({super.key});

  @override
  ConsumerState<SnapSlideTutorScreen> createState() =>
      _SnapSlideTutorScreenState();
}

class _SnapSlideTutorScreenState extends ConsumerState<SnapSlideTutorScreen> {
  final _questionCtrl = TextEditingController();

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  Future<void> _captureAndAnalyze(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;
      await ref.read(snapSlideProvider.notifier).analyzeCapturedSlide(
            imagePath: picked.path,
            customQuestion: _questionCtrl.text,
          );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final snap = ref.watch(snapSlideProvider);
    final palette = ref.watch(activeCareerThemeProvider);
    final deck = snap.activeDeck;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text('Snap-a-Slide AI Tutor'),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 32.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Capture Hero Card
            Container(
              padding: EdgeInsets.all(18.r),
              decoration: BoxDecoration(
                gradient: palette.heroGradient,
                borderRadius: BorderRadius.circular(22.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LearnovaBadgePill(
                    label: 'LEARNOVA AI VISION',
                    foregroundColor: palette.accent,
                    backgroundColor: Colors.white.withValues(alpha: 0.14),
                    icon: Icons.auto_awesome_rounded,
                  ),
                  10.verticalSpace,
                  Text(
                    'Snap Any Slide, Equation or Whiteboard',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  4.verticalSpace,
                  Text(
                    'Learnova AI explains it step-by-step and auto-generates interactive study flashcards.',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withValues(alpha: 0.82),
                      height: 1.4,
                    ),
                  ),
                  12.verticalSpace,
                  TextField(
                    controller: _questionCtrl,
                    style: TextStyle(fontSize: 12.5.sp, color: Colors.white),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.12),
                      hintText:
                          'Optional question (e.g. "Solve step 2" or "Explain formula")',
                      hintStyle: TextStyle(
                        fontSize: 11.5.sp,
                        color: Colors.white.withValues(alpha: 0.65),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12.r),
                        borderSide: BorderSide(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
                  ),
                  12.verticalSpace,
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: snap.isAnalyzing
                              ? null
                              : () => _captureAndAnalyze(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt_rounded, size: 18),
                          label: const Text('Snap Camera'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.accent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                      10.horizontalSpace,
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: snap.isAnalyzing
                              ? null
                              : () => _captureAndAnalyze(ImageSource.gallery),
                          icon: const Icon(
                            Icons.photo_library_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: const Text(
                            'Upload Slide',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (snap.isAnalyzing) ...[
              16.verticalSpace,
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(18.r),
                decoration: BoxDecoration(
                  color: AppColor.surface,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: palette.primary),
                ),
                child: Column(
                  children: [
                    CircularProgressIndicator(color: palette.primary),
                    12.verticalSpace,
                    Text(
                      'Learnova AI Vision is analyzing your slide & building flashcards...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (snap.errorMessage != null) ...[
              14.verticalSpace,
              Container(
                padding: EdgeInsets.all(14.r),
                decoration: BoxDecoration(
                  color: AppColor.missingLight,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Text(
                  snap.errorMessage!,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: AppColor.missing,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],

            // Saved Decks Selector Strip
            if (snap.decks.length > 1) ...[
              16.verticalSpace,
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: snap.decks.map((d) {
                    final selected = d.id == deck?.id;
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: ChoiceChip(
                        label: Text(
                          d.topic,
                          style: TextStyle(fontSize: 11.sp),
                        ),
                        selected: selected,
                        selectedColor: palette.primary,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : AppColor.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) =>
                            ref.read(snapSlideProvider.notifier).selectDeck(d),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            if (deck != null) ...[
              16.verticalSpace,
              if (deck.imagePath != null &&
                  File(deck.imagePath!).existsSync()) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: Image.file(
                    File(deck.imagePath!),
                    height: 165.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                14.verticalSpace,
              ],

              // Step-by-Step AI Explanation Card
              Container(
                padding: EdgeInsets.all(16.r),
                decoration: BoxDecoration(
                  color: AppColor.surface,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: AppColor.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            deck.topic,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColor.textPrimary,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await ref.read(studyHelpProvider.notifier).addNote(
                                  courseTag: 'AI Slide Note',
                                  title: deck.topic,
                                  content:
                                      '${deck.explanation}\n\nKey Takeaways:\n• ${deck.keyTakeaways.join('\n• ')}',
                                );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Saved to Daily Study Notes!'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.bookmark_add_outlined, size: 16),
                          label: const Text('Save Note'),
                        ),
                      ],
                    ),
                    6.verticalSpace,
                    Text(
                      deck.explanation,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: AppColor.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    if (deck.keyTakeaways.isNotEmpty) ...[
                      12.verticalSpace,
                      Text(
                        'Key Takeaways',
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textPrimary,
                        ),
                      ),
                      6.verticalSpace,
                      ...deck.keyTakeaways.map(
                        (item) => Padding(
                          padding: EdgeInsets.only(bottom: 4.h),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 14.r,
                                color: palette.accent,
                              ),
                              7.horizontalSpace,
                              Expanded(
                                child: Text(
                                  item,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: AppColor.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              18.verticalSpace,

              // Interactive Flip-Card Study Flashcards
              if (deck.flashcards.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Interactive Study Flashcards',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textPrimary,
                      ),
                    ),
                    Text(
                      'Card ${snap.cardIndex + 1} / ${deck.flashcards.length}',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: palette.primary,
                      ),
                    ),
                  ],
                ),
                10.verticalSpace,
                _buildFlipCard(
                  card: deck.flashcards[
                      snap.cardIndex.clamp(0, deck.flashcards.length - 1)],
                  isFlipped: snap.isFlipped,
                  palette: palette,
                  onTap: () => ref.read(snapSlideProvider.notifier).flipCard(),
                ),
                12.verticalSpace,
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(snapSlideProvider.notifier).prevCard(),
                        icon: const Icon(Icons.arrow_back_rounded, size: 16),
                        label: const Text('Prev'),
                      ),
                    ),
                    8.horizontalSpace,
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => ref
                            .read(snapSlideProvider.notifier)
                            .toggleMasteredCurrentCard(),
                        icon: Icon(
                          deck.flashcards[snap.cardIndex.clamp(
                                    0,
                                    deck.flashcards.length - 1,
                                  )]
                                  .mastered
                              ? Icons.check_circle_rounded
                              : Icons.star_outline_rounded,
                          size: 16,
                        ),
                        label: const Text('Got It'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColor.mastered,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    8.horizontalSpace,
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            ref.read(snapSlideProvider.notifier).nextCard(),
                        icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                        label: const Text('Next'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFlipCard({
    required StudyFlashcard card,
    required bool isFlipped,
    required CareerTrackThemePalette palette,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        transitionBuilder: (child, anim) =>
            ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
        child: Container(
          key: ValueKey('${card.front}_$isFlipped'),
          width: double.infinity,
          constraints: BoxConstraints(minHeight: 175.h),
          padding: EdgeInsets.all(20.r),
          decoration: BoxDecoration(
            gradient: isFlipped ? palette.heroGradient : null,
            color: isFlipped ? null : AppColor.surface,
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(
              color: card.mastered
                  ? AppColor.mastered
                  : (isFlipped ? palette.accent : palette.primary.withValues(alpha: 0.4)),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColor.shadow,
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isFlipped ? 'ANSWER' : 'QUESTION',
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: isFlipped ? palette.accent : palette.primary,
                    ),
                  ),
                  Text(
                    'Tap to flip',
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      color: isFlipped
                          ? Colors.white.withValues(alpha: 0.65)
                          : AppColor.textMuted,
                    ),
                  ),
                ],
              ),
              16.verticalSpace,
              Text(
                isFlipped ? card.back : card.front,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w800,
                  color: isFlipped ? Colors.white : AppColor.textPrimary,
                  height: 1.45,
                ),
              ),
              12.verticalSpace,
            ],
          ),
        ),
      ),
    );
  }
}
