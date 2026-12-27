import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/theme/career_track_theme.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import 'provider/learning_resources_provider.dart';
import 'widgets/category_chip_filter.dart';
import 'widgets/tutorial_card_widget.dart';
import 'widgets/video_player_modal.dart';

class LearningResourcesScreen extends ConsumerWidget {
  const LearningResourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(learningResourcesProvider);
    final palette = ref.watch(activeCareerThemeProvider);

    final filteredTutorials = state.tutorials.where((t) {
      final matchesCategory =
          state.activeCategory == 'All' || t.category == state.activeCategory;
      final q = state.searchQuery.toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.channelName.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q) ||
          t.keyTopics.any((topic) => topic.toLowerCase().contains(q));
      return matchesCategory && matchesQuery;
    }).toList();

    final stackPlaylistUrl = LearningResourcesNotifier.playlistUrlForStack(
      state.activeCategory,
    );
    final watchedInView = filteredTutorials
        .where((t) => state.watchedVideoIds.contains(t.videoId))
        .length;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 28.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search Bar
          TextField(
            onChanged: (val) {
              ref.read(learningResourcesProvider.notifier).setSearchQuery(val);
            },
            style: TextStyle(fontSize: 13.sp, color: AppColor.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search stack playlists, topics, channels...',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColor.textMuted,
                size: 20.r,
              ),
              fillColor: AppColor.surface,
            ),
          ),
          12.verticalSpace,
          // Stack Filter Chips
          const CategoryChipFilter(),
          14.verticalSpace,
          // Active Stack Playlist Banner
          if (filteredTutorials.isNotEmpty)
            Container(
              padding: EdgeInsets.all(15.r),
              decoration: BoxDecoration(
                gradient: palette.heroGradient,
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.playlist_play_rounded,
                        color: palette.accent,
                        size: 20.r,
                      ),
                      6.horizontalSpace,
                      Expanded(
                        child: Text(
                          state.activeCategory == 'All'
                              ? 'All Curated Stack Playlists'
                              : '${state.activeCategory} Playlist',
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontWeight: FontWeight.w800,
                            color: AppColor.textOnPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '$watchedInView/${filteredTutorials.length} watched',
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                  6.verticalSpace,
                  Text(
                    'Auto-synced with your active track (${state.syncedCareerTrack}). Tap any stack chip above to switch playlists.',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: Colors.white.withValues(alpha: 0.80),
                      height: 1.35,
                    ),
                  ),
                  12.verticalSpace,
                  Row(
                    children: [
                      Expanded(
                        child: BouncyScaleButton(
                          id: 'play_playlist_${state.activeCategory}',
                          onTap: () {
                            VideoPlayerModal.open(
                              context,
                              tutorial: filteredTutorials.first,
                              playlist: filteredTutorials,
                            );
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(vertical: 10.h),
                            decoration: BoxDecoration(
                              color: palette.accent,
                              borderRadius: BorderRadius.circular(11.r),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 18.r,
                                ),
                                5.horizontalSpace,
                                Text(
                                  'Play Playlist',
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (stackPlaylistUrl != null) ...[
                        10.horizontalSpace,
                        Expanded(
                          child: BouncyScaleButton(
                            id: 'open_youtube_playlist_${state.activeCategory}',
                            onTap: () async {
                              final uri = Uri.tryParse(stackPlaylistUrl);
                              if (uri != null) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(vertical: 10.h),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11.r),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.24),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.open_in_new_rounded,
                                    color: Colors.white,
                                    size: 15.r,
                                  ),
                                  5.horizontalSpace,
                                  Text(
                                    'YouTube List',
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          14.verticalSpace,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                state.activeCategory == 'All'
                    ? 'Curated Video Tutorials'
                    : '${state.activeCategory} Tutorials',
                style: TextStyle(
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                ),
              ),
              Text(
                '${filteredTutorials.length} videos',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AppColor.textMuted,
                ),
              ),
            ],
          ),
          10.verticalSpace,
          if (filteredTutorials.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 40.h),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.video_library_outlined,
                      size: 44.r,
                      color: AppColor.textMuted,
                    ),
                    10.verticalSpace,
                    Text(
                      "No tutorials found matching '${state.searchQuery}'",
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: AppColor.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...List.generate(filteredTutorials.length, (index) {
              final tutorial = filteredTutorials[index];
              return ScaleFadeEntrance(
                key: ValueKey('${state.activeCategory}_${tutorial.id}'),
                delay: Duration(milliseconds: (index * 55).clamp(0, 380)),
                child: TutorialCardWidget(
                  tutorial: tutorial,
                  playlist: filteredTutorials,
                ),
              );
            }),
        ],
      ),
    );
  }
}
