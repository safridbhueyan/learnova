import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/models/roadmap_model.dart';
import '../../../../core/theme/theme_extension/color_scheme.dart';

class RoadmapPhaseCardWidget extends StatelessWidget {
  final RoadmapPhaseModel phase;
  final VoidCallback onToggleStatus;

  const RoadmapPhaseCardWidget({
    super.key,
    required this.phase,
    required this.onToggleStatus,
  });

  @override
  Widget build(BuildContext context) {
    final isCompleted = phase.status == 'completed';
    final isInProgress = phase.status == 'inProgress';

    final statusColor = isCompleted
        ? AppColor.mastered
        : (isInProgress ? AppColor.primary : AppColor.textMuted);

    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: AppColor.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: isInProgress ? AppColor.primary : AppColor.cardBorder,
          width: isInProgress ? 1.6 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'MODULE 0${phase.phaseNumber} • ${phase.estimatedDuration}',
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isCompleted
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: isCompleted ? AppColor.mastered : AppColor.textMuted,
                  size: 23.r,
                ),
                onPressed: onToggleStatus,
              ),
            ],
          ),
          6.verticalSpace,
          Text(
            phase.title,
            style: TextStyle(
              fontSize: 15.5.sp,
              fontWeight: FontWeight.w800,
              color: AppColor.textPrimary,
            ),
          ),
          4.verticalSpace,
          Text(
            phase.subtitle,
            style: TextStyle(
              fontSize: 12.sp,
              color: AppColor.textSecondary,
              height: 1.35,
            ),
          ),
          12.verticalSpace,
          ...phase.resources.map((res) {
            return Padding(
              padding: EdgeInsets.only(bottom: 6.h),
              child: InkWell(
                borderRadius: BorderRadius.circular(8.r),
                onTap: () async {
                  final uri = Uri.tryParse(res.url);
                  if (uri != null) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 3.h),
                  child: Row(
                    children: [
                      Icon(
                        Icons.open_in_new_rounded,
                        size: 14.r,
                        color: AppColor.primary,
                      ),
                      8.horizontalSpace,
                      Expanded(
                        child: Text(
                          '${res.title} (${res.estimatedTime})',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w600,
                            color: AppColor.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          10.verticalSpace,
          Container(
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: AppColor.surfaceLight,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.terminal_rounded,
                      size: 15.r,
                      color: AppColor.accentSecondary,
                    ),
                    6.horizontalSpace,
                    Expanded(
                      child: Text(
                        'Capstone: ${phase.project.title}',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w800,
                          color: AppColor.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                4.verticalSpace,
                Text(
                  phase.project.description,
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
    );
  }
}
