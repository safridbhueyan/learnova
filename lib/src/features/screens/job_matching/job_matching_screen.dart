import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../core/theme/theme_extension/color_scheme.dart';
import 'provider/job_matching_provider.dart';
import 'widgets/job_card_widget.dart';
import 'widgets/job_detail_dialog.dart';

final _jobTypeFilterProvider =
    NotifierProvider<_JobTypeFilterNotifier, String>(
      _JobTypeFilterNotifier.new,
    );

class _JobTypeFilterNotifier extends Notifier<String> {
  @override
  String build() => 'All';

  void setFilter(String value) => state = value;
}

class JobMatchingScreen extends ConsumerWidget {
  const JobMatchingScreen({super.key});

  static const List<String> _filters = [
    'All',
    'Full-Time',
    'Internship',
    'Remote',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobs = ref.watch(jobMatchingProvider);
    final activeFilter = ref.watch(_jobTypeFilterProvider);

    final filteredJobs = activeFilter == 'All'
        ? jobs
        : jobs
              .where(
                (j) =>
                    j.type.toLowerCase().contains(activeFilter.toLowerCase()) ||
                    j.location.toLowerCase().contains(
                      activeFilter.toLowerCase(),
                    ),
              )
              .toList();

    return Scaffold(
      backgroundColor: AppColor.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Job Marketplace',
                style: TextStyle(
                  fontSize: 22.sp.clamp(19.0, 26.0),
                  fontWeight: FontWeight.w800,
                  color: AppColor.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              4.verticalSpace,
              Text(
                'Transparent skill-coverage compatibility across verified roles',
                style: TextStyle(
                  fontSize: 12.sp,
                  color: AppColor.textSecondary,
                ),
              ),
              16.verticalSpace,

              // Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((f) {
                    final selected = f == activeFilter;
                    return Padding(
                      padding: EdgeInsets.only(right: 8.w),
                      child: GestureDetector(
                        onTap: () => ref
                            .read(_jobTypeFilterProvider.notifier)
                            .setFilter(f),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: EdgeInsets.symmetric(
                            horizontal: 15.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColor.primaryDark
                                : AppColor.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: selected
                                  ? AppColor.primaryDark
                                  : AppColor.cardBorder,
                            ),
                          ),
                          child: Text(
                            f,
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? AppColor.textOnPrimary
                                  : AppColor.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              18.verticalSpace,

              ...filteredJobs.map((job) {
                return JobCardWidget(
                  job: job,
                  onTap: () {
                    showDialog<void>(
                      context: context,
                      builder: (context) => JobDetailDialog(job: job),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
