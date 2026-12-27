import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../../core/widgets/learnova_buttons.dart';
import '../../../../features/learning/application/skill_roadmap_lock_provider.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/models/learning_resource_model.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import '../learning_resources/widgets/video_player_modal.dart';
import '../student_profile/provider/student_profile_provider.dart';

/// Interactive visual Skill Roadmap Map with STRICT sequential tutorial locking.
/// Nodes stay locked until the preceding tutorial is actually completed.
class PersonalizedRoadmapScreen extends ConsumerWidget {
  const PersonalizedRoadmapScreen({super.key});

  void _openTutorialModal({
    required BuildContext context,
    required WidgetRef ref,
    required SkillRoadmapNode node,
    required bool isCompleted,
    required CareerTrackThemePalette palette,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColor.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.all(22.r),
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
              16.verticalSpace,
              Row(
                children: [
                  LearnovaBadgePill(
                    label: isCompleted
                        ? 'TUTORIAL COMPLETED'
                        : 'STEP ${node.stepNumber} • ${node.levelLabel.toUpperCase()}',
                    foregroundColor: isCompleted
                        ? AppColor.mastered
                        : palette.primary,
                    backgroundColor: isCompleted
                        ? AppColor.masteredLight
                        : palette.primarySubtle,
                    icon: isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.play_circle_outline_rounded,
                  ),
                ],
              ),
              12.verticalSpace,
              Text(
                node.skillName,
                style: TextStyle(
                  fontSize: 19.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              6.verticalSpace,
              Text(
                node.description,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColor.textSecondary,
                  height: 1.45,
                ),
              ),
              16.verticalSpace,
              Container(
                padding: EdgeInsets.all(12.r),
                decoration: BoxDecoration(
                  color: palette.primarySubtle,
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10.r),
                      child: SizedBox(
                        width: 88.w,
                        height: 54.h,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CachedNetworkImage(
                              imageUrl: node.thumbnailUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) => Container(
                                color: palette.primary,
                              ),
                            ),
                            Container(
                              color: Colors.black.withValues(alpha: 0.28),
                              child: Center(
                                child: Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 24.sp,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    12.horizontalSpace,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            node.tutorialTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w800,
                              color: AppColor.textPrimary,
                            ),
                          ),
                          3.verticalSpace,
                          Text(
                            '${node.tutorialChannel} • ${node.tutorialDuration}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              16.verticalSpace,
              LearnovaOutlinedButton(
                id: 'watch_tutorial_${node.id}',
                label: 'Watch Tutorial In-App',
                leadingIcon: Icons.play_circle_fill_rounded,
                onPressed: () async {
                  if (node.videoId.isNotEmpty && sheetContext.mounted) {
                    await VideoPlayerModal.open(
                      sheetContext,
                      tutorial: LearningResourceModel(
                        id: node.id,
                        videoId: node.videoId,
                        title: node.tutorialTitle,
                        channelName: node.tutorialChannel,
                        category: node.levelLabel,
                        duration: node.tutorialDuration,
                        difficulty: node.levelLabel,
                        youtubeUrl: node.tutorialUrl,
                        playlistUrl: node.playlistUrl,
                        views: 'Skill Roadmap Step ${node.stepNumber}',
                        rating: 4.9,
                        keyTopics: [node.levelLabel],
                        summary: node.description,
                      ),
                    );
                    return;
                  }
                  final uri = Uri.tryParse(node.tutorialUrl);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
              ),
              10.verticalSpace,
              if (!isCompleted)
                PulseGlowWrapper(
                  glowColor: palette.accent,
                  borderRadius: 14,
                  child: LearnovaPrimaryButton(
                    id: 'complete_tutorial_${node.id}',
                    label: 'Complete Tutorial & Unlock Next',
                    backgroundColor: palette.accent,
                    leadingIcon: Icons.lock_open_rounded,
                    onPressed: () async {
                      await ref
                          .read(skillRoadmapLockProvider.notifier)
                          .completeNodeTutorial(node.id);
                      if (!sheetContext.mounted) return;
                      Navigator.of(sheetContext).pop();
                      if (!context.mounted) return;
                      final unlockedName = ref
                          .read(skillRoadmapLockProvider)
                          .lastUnlockedSkillName;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          backgroundColor: palette.primaryDark,
                          content: Text(
                            unlockedName != null
                                ? 'Unlocked: $unlockedName'
                                : 'Tutorial completed!',
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roadmap = ref.watch(skillRoadmapLockProvider);
    final student = ref.watch(studentProfileProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    return Stack(
      children: [
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 32.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Animated Hero Banner
              ScaleFadeEntrance(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: EdgeInsets.all(18.r),
                  decoration: BoxDecoration(
                    gradient: palette.heroGradient,
                    borderRadius: BorderRadius.circular(22.r),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'LOCKED SKILL ROADMAP',
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w800,
                              color: palette.accent,
                              letterSpacing: 0.7,
                            ),
                          ),
                          if (roadmap.completedCount > 0)
                            GestureDetector(
                              onTap: () => ref
                                  .read(skillRoadmapLockProvider.notifier)
                                  .resetProgress(),
                              child: Text(
                                'Reset',
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withValues(alpha: 0.72),
                                ),
                              ),
                            ),
                        ],
                      ),
                      6.verticalSpace,
                      Text(
                        student.targetCareer,
                        style: TextStyle(
                          fontSize: 19.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textOnPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      12.verticalSpace,
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: roadmap.completionRatio,
                          minHeight: 7.h,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            palette.accent,
                          ),
                        ),
                      ),
                      8.verticalSpace,
                      Text(
                        roadmap.isCurrentStackMastered
                            ? 'All ${roadmap.nodes.length} tutorials mastered in ${roadmap.activeStackKey}!'
                            : '${roadmap.completedCount} of ${roadmap.nodes.length} tutorials completed • Progress saved per stack',
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: Colors.white.withValues(alpha: 0.80),
                        ),
                      ),
                      if (roadmap.allStacksProgress.isNotEmpty) ...[
                        10.verticalSpace,
                        Wrap(
                          spacing: 6.w,
                          runSpacing: 6.h,
                          children: roadmap.allStacksProgress.map((s) {
                            return Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 9.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: s.isMastered
                                    ? AppColor.mastered.withValues(alpha: 0.25)
                                    : Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: s.isMastered
                                      ? AppColor.mastered
                                      : Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Text(
                                s.isMastered
                                    ? '${s.stackName} ${s.completed}/${s.total} ✓'
                                    : '${s.stackName} ${s.completed}/${s.total}',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              22.verticalSpace,

              // Visual Winding Skill Map
              ...List.generate(roadmap.nodes.length, (index) {
                final node = roadmap.nodes[index];
                final isCompleted = roadmap.isNodeCompleted(node.id);
                final isUnlocked = roadmap.isNodeUnlocked(index);
                final isCurrentActive = isUnlocked && !isCompleted;
                final isLast = index == roadmap.nodes.length - 1;
                final shakeCount = roadmap.lastShakenNodeId == node.id
                    ? roadmap.shakeTriggerCounter
                    : 0;

                return SlideFadeEntrance(
                  delay: Duration(milliseconds: 90 + (index * 95)),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left Map Spine & Node Circle
                        SizedBox(
                          width: 48.w,
                          child: Column(
                            children: [
                              PulseGlowWrapper(
                                enabled: isCurrentActive,
                                glowColor: palette.primary,
                                borderRadius: 999,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  width: 40.r,
                                  height: 40.r,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: isCompleted
                                        ? AppColor.accentGradient
                                        : (isCurrentActive
                                              ? palette.primaryGradient
                                              : null),
                                    color: (!isUnlocked)
                                        ? AppColor.surfaceLight
                                        : null,
                                    border: Border.all(
                                      color: isCompleted
                                          ? AppColor.mastered
                                          : (isCurrentActive
                                                ? palette.primary
                                                : AppColor.cardBorder),
                                      width: 2,
                                    ),
                                  ),
                                  child: Center(
                                    child: isCompleted
                                        ? Icon(
                                            Icons.check_rounded,
                                            color: AppColor.textOnPrimary,
                                            size: 20.sp,
                                          )
                                        : (isUnlocked
                                              ? Text(
                                                  '${node.stepNumber}',
                                                  style: TextStyle(
                                                    fontSize: 15.sp,
                                                    fontWeight: FontWeight.w900,
                                                    color:
                                                        AppColor.textOnPrimary,
                                                  ),
                                                )
                                              : Icon(
                                                  Icons.lock_rounded,
                                                  color: AppColor.textMuted,
                                                  size: 18.sp,
                                                )),
                                  ),
                                ),
                              ),
                              if (!isLast)
                                Expanded(
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 350),
                                    width: 4.w,
                                    margin: EdgeInsets.symmetric(vertical: 4.h),
                                    decoration: BoxDecoration(
                                      color: isCompleted
                                          ? AppColor.mastered
                                          : AppColor.cardBorder,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        10.horizontalSpace,

                        // Right Node Card (Shakes if locked & tapped!)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 16.h),
                            child: ShakeOnTrigger(
                              shakeKey: shakeCount,
                              child: GestureDetector(
                                onTap: () {
                                  if (!isUnlocked) {
                                    ref
                                        .read(skillRoadmapLockProvider.notifier)
                                        .triggerLockedShake(node.id);
                                    final prevTitle =
                                        roadmap.nodes[index - 1].skillName;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        backgroundColor: AppColor.primaryDark,
                                        content: Text(
                                          'Locked! Complete "$prevTitle" tutorial first to unlock.',
                                        ),
                                      ),
                                    );
                                    return;
                                  }
                                  _openTutorialModal(
                                    context: context,
                                    ref: ref,
                                    node: node,
                                    isCompleted: isCompleted,
                                    palette: palette,
                                  );
                                },
                                child: AnimatedOpacity(
                                  duration: const Duration(milliseconds: 280),
                                  opacity: isUnlocked ? 1.0 : 0.62,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    padding: EdgeInsets.all(16.r),
                                    decoration: BoxDecoration(
                                      color: isUnlocked
                                          ? AppColor.surface
                                          : AppColor.surfaceLight,
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: isCompleted
                                            ? AppColor.mastered
                                            : (isCurrentActive
                                                  ? palette.primary
                                                  : AppColor.cardBorder),
                                        width: isCurrentActive ? 1.9 : 1.1,
                                      ),
                                      boxShadow: isCurrentActive
                                          ? [
                                              BoxShadow(
                                                color: palette.primary
                                                    .withValues(alpha: 0.14),
                                                blurRadius: 16,
                                                offset: const Offset(0, 6),
                                              ),
                                            ]
                                          : const [],
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Flexible(
                                              child: LearnovaBadgePill(
                                                label: isCompleted
                                                    ? 'COMPLETED'
                                                    : (isCurrentActive
                                                          ? 'ACTIVE • ${node.levelLabel.toUpperCase()}'
                                                          : 'LOCKED'),
                                                foregroundColor: isCompleted
                                                    ? AppColor.mastered
                                                    : (isCurrentActive
                                                          ? palette.primary
                                                          : AppColor.textMuted),
                                                backgroundColor: isCompleted
                                                    ? AppColor.masteredLight
                                                    : (isCurrentActive
                                                          ? palette
                                                                .primarySubtle
                                                          : Colors.black
                                                                .withValues(
                                                                  alpha: 0.05,
                                                                )),
                                                icon: isCompleted
                                                    ? Icons.verified_rounded
                                                    : (isCurrentActive
                                                          ? Icons.bolt_rounded
                                                          : Icons.lock_rounded),
                                              ),
                                            ),
                                            Text(
                                              node.tutorialDuration,
                                              style: TextStyle(
                                                fontSize: 10.5.sp,
                                                fontWeight: FontWeight.w700,
                                                color: AppColor.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                        8.verticalSpace,
                                        Text(
                                          node.skillName,
                                          style: TextStyle(
                                            fontSize: 15.sp,
                                            fontWeight: FontWeight.w800,
                                            color: AppColor.textPrimary,
                                          ),
                                        ),
                                        4.verticalSpace,
                                        Text(
                                          isUnlocked
                                              ? node.tutorialTitle
                                              : 'Finish Step ${node.stepNumber - 1} tutorial to unlock this skill.',
                                          style: TextStyle(
                                            fontSize: 12.sp,
                                            color: AppColor.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        // Celebration burst on every tutorial completion!
        CelebrationBurstOverlay(
          triggerId: roadmap.celebrationCounter,
          colors: [palette.primary, palette.accent, AppColor.mastered, AppColor.info],
        ),
      ],
    );
  }
}
