import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/animations/app_animations.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import 'provider/learning_resources_provider.dart';
import 'widgets/category_chip_filter.dart';
import 'widgets/tutorial_card_widget.dart';

class LearningResourcesScreen extends ConsumerWidget {
  const LearningResourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(learningResourcesProvider);

    final filteredTutorials = state.tutorials.where((t) {
      final matchesCategory =
          state.activeCategory == 'All' || t.category == state.activeCategory;
      final q = state.searchQuery.toLowerCase();
      final matchesQuery =
          q.isEmpty ||
          t.title.toLowerCase().contains(q) ||
          t.channelName.toLowerCase().contains(q) ||
          t.keyTopics.any((topic) => topic.toLowerCase().contains(q));
      return matchesCategory && matchesQuery;
    }).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(18.w, 4.h, 18.w, 24.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: (val) {
              ref.read(learningResourcesProvider.notifier).setSearchQuery(val);
            },
            style: TextStyle(fontSize: 13.sp, color: AppColor.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search curated tutorials, topics, channels...',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppColor.textMuted,
                size: 20.r,
              ),
              fillColor: AppColor.surface,
            ),
          ),
          12.verticalSpace,
          const CategoryChipFilter(),
          14.verticalSpace,
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Curated Video Playlists',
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
                key: ValueKey(tutorial.id),
                delay: Duration(milliseconds: index * 65),
                child: TutorialCardWidget(tutorial: tutorial),
              );
            }),
        ],
      ),
    );
  }
}
