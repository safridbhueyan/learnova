import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../../app/theme/career_track_theme.dart';
import '../../../../core/animations/app_animations.dart';
import '../../../../core/models/learning_resource_model.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../provider/learning_resources_provider.dart';
import 'video_player_modal.dart';

class TutorialCardWidget extends ConsumerWidget {
  final LearningResourceModel tutorial;
  final List<LearningResourceModel> playlist;

  const TutorialCardWidget({
    super.key,
    required this.tutorial,
    this.playlist = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(activeCareerThemeProvider);
    final isWatched = ref.watch(
      learningResourcesProvider.select(
        (s) => s.watchedVideoIds.contains(tutorial.videoId),
      ),
    );

    void launchPlayer() {
      VideoPlayerModal.open(
        context,
        tutorial: tutorial,
        playlist: playlist.isNotEmpty ? playlist : [tutorial],
      );
    }

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isWatched
              ? AppColor.mastered.withValues(alpha: 0.45)
              : AppColor.cardBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Real YouTube Thumbnail Banner
          GestureDetector(
            onTap: launchPlayer,
            child: ClipRRect(
              borderRadius: BorderRadius.vertical(top: Radius.circular(17.r)),
              child: SizedBox(
                height: 158.h,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: tutorial.thumbnailUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Container(
                        decoration: BoxDecoration(
                          gradient: palette.heroGradient,
                        ),
                      ),
                      errorWidget: (_, _, _) => Container(
                        decoration: BoxDecoration(
                          gradient: palette.heroGradient,
                        ),
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.18),
                            Colors.black.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ),
                    // Top-left stack & playlist badge
                    Positioned(
                      left: 12.w,
                      top: 12.h,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 9.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Text(
                          tutorial.playlistOrder != null
                              ? '${tutorial.category} • #${tutorial.playlistOrder}'
                              : tutorial.category,
                          style: TextStyle(
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    // Top-right bookmark & watched indicator
                    Positioned(
                      right: 10.w,
                      top: 10.h,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isWatched)
                            Container(
                              margin: EdgeInsets.only(right: 6.w),
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColor.mastered,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 12.r,
                                  ),
                                  3.horizontalSpace,
                                  Text(
                                    'Watched',
                                    style: TextStyle(
                                      fontSize: 9.5.sp,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          GestureDetector(
                            onTap: () {
                              ref
                                  .read(learningResourcesProvider.notifier)
                                  .toggleBookmark(tutorial.id);
                            },
                            child: Container(
                              padding: EdgeInsets.all(7.r),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                tutorial.isBookmarked
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                color: tutorial.isBookmarked
                                    ? AppColor.needsImprovement
                                    : Colors.white,
                                size: 17.r,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Center YouTube play button
                    Center(
                      child: Container(
                        width: 54.r,
                        height: 38.r,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF0000).withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(12.r),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 28.r,
                        ),
                      ),
                    ),
                    // Bottom-right difficulty tag
                    Positioned(
                      right: 12.w,
                      bottom: 10.h,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.5.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          tutorial.difficulty,
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Card Body
          Padding(
            padding: EdgeInsets.all(14.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tutorial.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w800,
                    color: AppColor.textPrimary,
                    height: 1.3,
                  ),
                ),
                6.verticalSpace,
                Row(
                  children: [
                    Icon(
                      Icons.smart_display_rounded,
                      size: 14.r,
                      color: const Color(0xFFFF0000),
                    ),
                    5.horizontalSpace,
                    Expanded(
                      child: Text(
                        tutorial.channelName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w600,
                          color: AppColor.textSecondary,
                        ),
                      ),
                    ),
                    8.horizontalSpace,
                    Icon(
                      Icons.star_rounded,
                      size: 14.r,
                      color: AppColor.needsImprovement,
                    ),
                    2.horizontalSpace,
                    Text(
                      tutorial.rating.toStringAsFixed(1),
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w700,
                        color: AppColor.textPrimary,
                      ),
                    ),
                  ],
                ),
                10.verticalSpace,
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: tutorial.keyTopics
                      .take(4)
                      .map(
                        (topic) => Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 3.5.h,
                          ),
                          decoration: BoxDecoration(
                            color: palette.primarySubtle,
                            borderRadius: BorderRadius.circular(7.r),
                          ),
                          child: Text(
                            topic,
                            style: TextStyle(
                              fontSize: 10.sp,
                              fontWeight: FontWeight.w700,
                              color: palette.primary,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                12.verticalSpace,
                BouncyScaleButton(
                  id: 'watch_in_app_${tutorial.id}',
                  onTap: launchPlayer,
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: 11.h),
                    decoration: BoxDecoration(
                      color: palette.primary,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.play_circle_filled_rounded,
                          color: AppColor.textOnPrimary,
                          size: 18.r,
                        ),
                        7.horizontalSpace,
                        Text(
                          'Watch In-App',
                          style: TextStyle(
                            fontSize: 12.5.sp,
                            fontWeight: FontWeight.w700,
                            color: AppColor.textOnPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
