import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../../../app/theme/career_track_theme.dart';
import '../../../../core/models/learning_resource_model.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';
import '../provider/learning_resources_provider.dart';

class VideoPlayerModal extends ConsumerStatefulWidget {
  final LearningResourceModel tutorial;
  final List<LearningResourceModel> playlist;

  const VideoPlayerModal({
    super.key,
    required this.tutorial,
    this.playlist = const [],
  });

  static Future<void> open(
    BuildContext context, {
    required LearningResourceModel tutorial,
    List<LearningResourceModel> playlist = const [],
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VideoPlayerModal(
        tutorial: tutorial,
        playlist: playlist,
      ),
    );
  }

  @override
  ConsumerState<VideoPlayerModal> createState() => _VideoPlayerModalState();
}

class _VideoPlayerModalState extends ConsumerState<VideoPlayerModal> {
  late final YoutubePlayerController _controller;
  late final ValueNotifier<LearningResourceModel> _currentVideoNotifier;

  @override
  void initState() {
    super.initState();
    _currentVideoNotifier = ValueNotifier<LearningResourceModel>(
      widget.tutorial,
    );
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.tutorial.videoId,
      autoPlay: true,
      params: const YoutubePlayerParams(
        showFullscreenButton: true,
        enableCaption: true,
        strictRelatedVideos: true,
      ),
    );
  }

  @override
  void dispose() {
    _currentVideoNotifier.dispose();
    _controller.close();
    super.dispose();
  }

  void _selectPlaylistVideo(LearningResourceModel next) {
    if (_currentVideoNotifier.value.videoId == next.videoId) return;
    _currentVideoNotifier.value = next;
    _controller.loadVideoById(videoId: next.videoId);
  }

  Future<void> _openExternalUrl(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ref.watch(activeCareerThemeProvider);
    final watchedIds = ref.watch(
      learningResourcesProvider.select((s) => s.watchedVideoIds),
    );
    final queue = widget.playlist.isNotEmpty
        ? widget.playlist
        : [widget.tutorial];

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: Column(
        children: [
          10.verticalSpace,
          Container(
            width: 42.w,
            height: 4.h,
            decoration: BoxDecoration(
              color: AppColor.cardBorder,
              borderRadius: BorderRadius.circular(10.r),
            ),
          ),
          12.verticalSpace,
          // Embedded YouTube Player (16:9)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16.r),
              child: YoutubePlayer(
                controller: _controller,
                aspectRatio: 16 / 9,
              ),
            ),
          ),
          // Active video details + Playlist queue
          Expanded(
            child: ValueListenableBuilder<LearningResourceModel>(
              valueListenable: _currentVideoNotifier,
              builder: (context, current, _) {
                final isWatched = watchedIds.contains(current.videoId);
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(18.w, 16.h, 18.w, 24.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: palette.primarySubtle,
                              borderRadius: BorderRadius.circular(8.r),
                            ),
                            child: Text(
                              '${current.category} • ${current.difficulty}',
                              style: TextStyle(
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w700,
                                color: palette.primary,
                              ),
                            ),
                          ),
                          8.horizontalSpace,
                          if (isWatched)
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 4.h,
                              ),
                              decoration: BoxDecoration(
                                color: AppColor.masteredLight,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 12.r,
                                    color: AppColor.mastered,
                                  ),
                                  4.horizontalSpace,
                                  Text(
                                    'Watched',
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.w700,
                                      color: AppColor.mastered,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const Spacer(),
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 20.r,
                              color: AppColor.textSecondary,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      8.verticalSpace,
                      Text(
                        current.title,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textPrimary,
                          height: 1.3,
                        ),
                      ),
                      6.verticalSpace,
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14.r,
                            color: AppColor.textSecondary,
                          ),
                          5.horizontalSpace,
                          Expanded(
                            child: Text(
                              '${current.channelName} • ${current.views}',
                              style: TextStyle(
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColor.textSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      12.verticalSpace,
                      Text(
                        current.summary,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          color: AppColor.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      14.verticalSpace,
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: isWatched
                                  ? null
                                  : () {
                                      ref
                                          .read(
                                            learningResourcesProvider.notifier,
                                          )
                                          .markVideoWatched(current.videoId);
                                    },
                              icon: Icon(
                                isWatched
                                    ? Icons.check_circle_rounded
                                    : Icons.check_circle_outline_rounded,
                                size: 17.r,
                              ),
                              label: Text(
                                isWatched ? 'Completed' : 'Mark Watched',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: palette.primary,
                                foregroundColor: AppColor.textOnPrimary,
                                disabledBackgroundColor: AppColor.masteredLight,
                                disabledForegroundColor: AppColor.mastered,
                                elevation: 0,
                                padding: EdgeInsets.symmetric(vertical: 11.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                            ),
                          ),
                          10.horizontalSpace,
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _openExternalUrl(
                                current.playlistUrl ?? current.youtubeUrl,
                              ),
                              icon: Icon(
                                Icons.playlist_play_rounded,
                                size: 18.r,
                                color: palette.primary,
                              ),
                              label: Text(
                                current.playlistUrl != null
                                    ? 'Full Playlist'
                                    : 'Open YouTube',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.w700,
                                  color: palette.primary,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: palette.primary),
                                padding: EdgeInsets.symmetric(vertical: 11.h),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (queue.length > 1) ...[
                        20.verticalSpace,
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${current.category} Playlist Queue',
                              style: TextStyle(
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColor.textPrimary,
                              ),
                            ),
                            Text(
                              '${queue.length} videos',
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                fontWeight: FontWeight.w600,
                                color: AppColor.textMuted,
                              ),
                            ),
                          ],
                        ),
                        10.verticalSpace,
                        ...List.generate(queue.length, (idx) {
                          final item = queue[idx];
                          final isPlaying = item.videoId == current.videoId;
                          final itemWatched = watchedIds.contains(item.videoId);
                          return Padding(
                            padding: EdgeInsets.only(bottom: 10.h),
                            child: Material(
                              color: isPlaying
                                  ? palette.primarySubtle
                                  : AppColor.surfaceLight,
                              borderRadius: BorderRadius.circular(14.r),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => _selectPlaylistVideo(item),
                                child: Container(
                                  padding: EdgeInsets.all(10.r),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14.r),
                                    border: Border.all(
                                      color: isPlaying
                                          ? palette.primary
                                          : AppColor.cardBorder,
                                      width: isPlaying ? 1.4 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          10.r,
                                        ),
                                        child: SizedBox(
                                          width: 84.w,
                                          height: 50.h,
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              CachedNetworkImage(
                                                imageUrl: item.thumbnailUrl,
                                                fit: BoxFit.cover,
                                                placeholder: (_, _) =>
                                                    Container(
                                                      color:
                                                          AppColor.surfaceLight,
                                                    ),
                                                errorWidget: (_, _, _) =>
                                                    Container(
                                                      color: palette.primaryDark,
                                                      child: Icon(
                                                        Icons.play_arrow_rounded,
                                                        color: Colors.white,
                                                        size: 20.r,
                                                      ),
                                                    ),
                                              ),
                                              Container(
                                                color: Colors.black.withValues(
                                                  alpha: 0.25,
                                                ),
                                                child: Center(
                                                  child: Icon(
                                                    isPlaying
                                                        ? Icons
                                                              .equalizer_rounded
                                                        : Icons
                                                              .play_arrow_rounded,
                                                    color: Colors.white,
                                                    size: 20.r,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      10.horizontalSpace,
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12.sp,
                                                fontWeight: isPlaying
                                                    ? FontWeight.w800
                                                    : FontWeight.w700,
                                                color: isPlaying
                                                    ? palette.primary
                                                    : AppColor.textPrimary,
                                              ),
                                            ),
                                            3.verticalSpace,
                                            Text(
                                              '${idx + 1}. ${item.channelName}',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 10.5.sp,
                                                color: AppColor.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (itemWatched)
                                        Icon(
                                          Icons.check_circle_rounded,
                                          size: 18.r,
                                          color: AppColor.mastered,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
